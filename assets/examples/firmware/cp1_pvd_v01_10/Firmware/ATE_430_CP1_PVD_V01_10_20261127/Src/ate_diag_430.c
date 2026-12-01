#include "ate_diag_430.h"

#ifndef ATE430_HOST_TEST
#include "py32f4xx.h"
#else
/* 主机回归仅替代临界区/屏障，实际码字组合和首错逻辑使用本源文件。 */
uint32_t ATE430_DiagHostEnterCritical(void);
void ATE430_DiagHostLeaveCritical(uint32_t saved_mask);
void ATE430_DiagHostBarrier(void);
#endif

/* scatter显式放入0x20000000的4字节UNINIT区。
 * 不能初始化为0，否则会把ATE的启动前哨兵变成普通加载数据。 */
volatile uint32_t g_ate430_diag_word
    __attribute__((section(".bss.ate_diag_430"), aligned(4), used));

static uint32_t enter_critical(void)
{
#ifdef ATE430_HOST_TEST
    return ATE430_DiagHostEnterCritical();
#else
    uint32_t saved_mask;

    saved_mask = __get_PRIMASK();
    __disable_irq();
    return saved_mask;
#endif
}

static void leave_critical(uint32_t saved_mask)
{
#ifdef ATE430_HOST_TEST
    ATE430_DiagHostLeaveCritical(saved_mask);
#else
    __set_PRIMASK(saved_mask);
#endif
}

static void store_word(uint32_t value)
{
    /* 对齐的单次32位写；低功耗/调试读取前提交到实际存储。
     * volatile不代替临界区，主流程与普通ISR不能同时读改写。 */
    g_ate430_diag_word = value;
#ifdef ATE430_HOST_TEST
    ATE430_DiagHostBarrier();
#else
    __DSB();
#endif
}

void ATE430_DiagBoot(void)
{
    uint32_t saved_mask;

    saved_mask = enter_critical();
    store_word(ATE430_DIAG_BOOT);
    leave_critical(saved_mask);
}

void ATE430_DiagMark(uint8_t test, uint8_t subtest, uint8_t stage)
{
    uint32_t saved_mask;
    uint32_t value;

    saved_mask = enter_critical();

    if ((g_ate430_diag_word & 0xFFUL) == ATE_DIAG_ERROR_NONE)
    {
        value = ((uint32_t)test << 24) |
                ((uint32_t)subtest << 16) |
                ((uint32_t)stage << 8);
        store_word(value);
    }

    leave_critical(saved_mask);
}

void ATE430_DiagStage(uint8_t stage)
{
    uint32_t saved_mask;
    uint32_t value;

    saved_mask = enter_critical();
    value = g_ate430_diag_word;

    if ((value & 0xFFUL) == ATE_DIAG_ERROR_NONE)
    {
        store_word((value & 0xFFFF0000UL) | ((uint32_t)stage << 8));
    }

    leave_critical(saved_mask);
}

void ATE430_DiagFail(uint8_t error)
{
    uint32_t saved_mask;
    uint32_t value;

    /* EE=00是无软件错误，不得拿它执行“失败锁存”。 */
    if (error == ATE_DIAG_ERROR_NONE)
    {
        return;
    }

    saved_mask = enter_critical();
    value = g_ate430_diag_word;

    if ((value & 0xFFUL) == ATE_DIAG_ERROR_NONE)
    {
        store_word((value & 0xFFFFFF00UL) | (uint32_t)error);
    }

    leave_critical(saved_mask);
}

uint32_t ATE430_DiagRead(void)
{
    return g_ate430_diag_word;
}

uint8_t ATE430_WaitRegister(volatile const uint32_t *reg,
                            uint32_t mask,
                            uint32_t expected,
                            uint32_t poll_limit,
                            uint8_t stage,
                            uint8_t timeout_error)
{
    ATE430_DiagStage(stage);

    while ((*reg & mask) != expected)
    {
        if (poll_limit == 0UL)
        {
            ATE430_DiagFail(timeout_error);
            return 0U;
        }

        poll_limit--;
    }

    return 1U;
}

#ifndef ATE430_HOST_TEST
/* 致命异常只尽力锁存EE=E0并停住，保留原TT/SS/PP及已有首错。
 * 不使用被异常破坏的栈，不保存额外寄存器/PC，也不触碰烧录口。
 * 若SRAM或总线本身已不可访问，仍不能保证这次写入成功。 */
__attribute__((naked, noreturn)) void HardFault_Handler(void)
{
    __asm volatile(
        "ldr r0, =g_ate430_diag_word\n"
        "ldr r1, [r0]\n"
        "tst r1, #0xff\n"
        "bne 1f\n"
        "orr r1, r1, #0xe0\n"
        "str r1, [r0]\n"
        "dsb sy\n"
        "1: b 1b\n"
    );
}

void MemManage_Handler(void) __attribute__((alias("HardFault_Handler")));
void BusFault_Handler(void) __attribute__((alias("HardFault_Handler")));
void UsageFault_Handler(void) __attribute__((alias("HardFault_Handler")));
void SecureFault_Handler(void) __attribute__((alias("HardFault_Handler")));
#endif
