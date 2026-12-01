#include "ate_iwdg_430.h"
#include "ate_diag_430.h"
#include "ate_result_430.h"

#ifndef ATE430_HOST_TEST
#include "py32f4xx.h"
#else
#include "iwdg_host_430.h"
#endif

#define IWDG_BUSY (IWDG_SR_PVU | IWDG_SR_RVU)
#define FLASH_BUSY (FLASH_SR_BSY0 | FLASH_SR_BSY1)
#define FLASH_ERRORS (FLASH_SR_WRPERR | FLASH_SR_RDERR | FLASH_SR_VRPRGERR | \
                      FLASH_SR_VRERSERR | FLASH_SR_OPTWERR | FLASH_SR_OPTVERR)
#define RESET_OTHER (RCC_CSR_PWRRSTF | RCC_CSR_SFTRSTF | RCC_CSR_WWDGRSTF | \
                     RCC_CSR_LPWRRSTF | RCC_CSR_OBLRSTF | RCC_CSR_PLLULRSTF)

/* SDK IWDG字段声明为16位，但本产品已验证流程要求word访问。
 * 通过void指针接受字段地址，在唯一读写点显式转为32位；保持原实际访问宽度。
 * 不修改PR/RLR时序、喂狗或复位判据，也不全局抑制类型告警。
 */
static uint32_t read_register(volatile void *reg)
{
#ifdef ATE430_HOST_TEST
    return ATE430_IwdgHostRead((volatile uint32_t *)reg);
#else
    return *(volatile uint32_t *)reg;
#endif
}

static void write_register(volatile void *reg, uint32_t value)
{
#ifdef ATE430_HOST_TEST
    ATE430_IwdgHostWrite((volatile uint32_t *)reg, value);
#else
    *(volatile uint32_t *)reg = value;
    __DSB();
#endif
}

static void feed(void)
{
    write_register(&IWDG->KR, 0xAAAAUL);
}

static uint8_t wait_bits(volatile void *reg, uint32_t mask, uint32_t expected,
                         uint8_t keep_alive, uint8_t stage, uint8_t error)
{
    uint32_t remaining = ATE430_IWDG_POLL_LIMIT;

    ATE430_DiagStage(stage);
    while ((read_register(reg) & mask) != expected)
    {
        if (keep_alive != 0U)
        {
            feed();
        }
        if (remaining == 0UL)
        {
            ATE430_DiagFail(error);
            return 0U;
        }
        remaining--;
    }
    return 1U;
}

static uint8_t backup_access(uint8_t keep_alive)
{
    write_register(&RCC->APBENR4, read_register(&RCC->APBENR4) | RCC_APBENR4_PWREN);
    write_register(&PWR->CR1, read_register(&PWR->CR1) | PWR_CR1_DBP);
    return wait_bits(&RCC->APBENR4, RCC_APBENR4_PWREN, RCC_APBENR4_PWREN, keep_alive,
                     ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) != 0U &&
           wait_bits(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP, keep_alive,
                     ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) != 0U;
}

static uint8_t marker_write(uint32_t marker)
{
    /* 非零魔数写后比较提供本轮依据，不能仅凭复位标志或读到全0宣布成功。
     * BKP访问不改RTC源、不BDRST；避免为了续测标记破坏其他备份数据。 */
    write_register(&RTC->BKPDR4, marker);
    if (read_register(&RTC->BKPDR4) != marker)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    return 1U;
}

static uint8_t backup_clock(uint8_t keep_alive)
{
    uint32_t value = read_register(&RCC->BDCR);
    /* 与已通过BKP路径对齐：无源才选LSI；已有源保留，绝不BDRST清阶段。 */
    value |= RCC_BDCR_LSION;
    write_register(&RCC->BDCR, value);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY, keep_alive,
                  ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    value = read_register(&RCC->BDCR);
    if ((value & RCC_BDCR_RTCSEL) == 0UL) { value |= RCC_BDCR_RTCSEL_1; }
    value |= RCC_BDCR_RTCEN;
    write_register(&RCC->BDCR, value);
    return wait_bits(&RCC->BDCR, RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN,
                     value & (RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN), keep_alive,
                     ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static uint8_t clock_on(uint8_t keep_alive)
{
    if (backup_access(keep_alive) == 0U)
    {
        return 0U;
    }
    write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_LSION);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY, keep_alive,
                  ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    return backup_clock(keep_alive);
}

static uint8_t watchdog_config(uint32_t prescaler, uint32_t reload, uint8_t keep_alive)
{
    /* RM要求每次改PR/RLR前相应更新位为0。AAAA会重新上锁，因此每次写前解锁。 */
    if (wait_bits(&IWDG->SR, IWDG_BUSY, 0UL, keep_alive,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&IWDG->KR, 0x5555UL);
    write_register(&IWDG->PR, prescaler);
    if (wait_bits(&IWDG->SR, IWDG_SR_PVU, 0UL, keep_alive,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&IWDG->KR, 0x5555UL);
    write_register(&IWDG->RLR, reload);
    if (wait_bits(&IWDG->SR, IWDG_BUSY, 0UL, keep_alive,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    if ((read_register(&IWDG->PR) & 7UL) != prescaler ||
        (read_register(&IWDG->RLR) & 0xFFFUL) != reload)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    feed();
    return 1U;
}

static uint8_t recovery_window(void)
{
    /* 先立即重装当前计数，再扩到/256、FFF。整个等待期间继续喂狗。
     * 不写CCCC；失败后的Hold也喂狗，不让恢复错误变成循环复位。 */
    feed();
    return watchdog_config(6UL, 0xFFFUL, 1U);
}

static uint8_t clear_reset_flags(uint8_t keep_alive)
{
    write_register(&RCC->CSR, read_register(&RCC->CSR) | RCC_CSR_RMVF);
    return wait_bits(&RCC->CSR, RESET_OTHER | RCC_CSR_IWDGRSTF | RCC_CSR_PINRSTF, 0UL,
                     keep_alive, ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static uint8_t program_mode(uint32_t target, uint8_t keep_alive)
{
    uint32_t loaded;
    uint32_t old_control;
    uint8_t passed = 0U;

    ATE430_DiagStage(ATE_DIAG_STAGE_SAVE);
    loaded = read_register(&FLASH->OPTR1);
    if ((loaded & FLASH_OPTR1_IWDG_SW) == target)
    {
        return 1U;
    }
    if (wait_bits(&FLASH->SR, FLASH_BUSY, 0UL, keep_alive,
                  ATE_DIAG_STAGE_SAVE, ATE_DIAG_ERROR_TIMEOUT) == 0U)
    {
        return 0U;
    }
    /* 不清掉已有错误再假装编程正常；旧EOP仅在本次操作前清除。 */
    if ((read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
        return 0U;
    }
    old_control = read_register(&FLASH->CR);
    if ((old_control & (FLASH_CR_PG | FLASH_CR_PER | FLASH_CR_MER | FLASH_CR_SER |
                        FLASH_CR_UPG | FLASH_CR_UPER | FLASH_CR_OPTSTRT | FLASH_CR_PGSTRT |
                        FLASH_CR_OBL_LAUNCH)) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }
    if ((old_control & FLASH_CR_LOCK) != 0UL)
    {
        write_register(&FLASH->KEYR, FLASH_KEY1);
        write_register(&FLASH->KEYR, FLASH_KEY2);
    }
    if ((read_register(&FLASH->CR) & FLASH_CR_OPTLOCK) != 0UL)
    {
        write_register(&FLASH->OPTKEYR, FLASH_OPTKEY1);
        write_register(&FLASH->OPTKEYR, FLASH_OPTKEY2);
    }
    if ((read_register(&FLASH->CR) & (FLASH_CR_LOCK | FLASH_CR_OPTLOCK)) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        goto finish;
    }

    /* 只改IWDG_SW；其余OPTR1位和其他选项寄存器不写，禁止整字默认值覆盖生产配置。 */
    write_register(&FLASH->SR, FLASH_SR_EOP);
    write_register(&FLASH->OPTR1, (loaded & ~FLASH_OPTR1_IWDG_SW) | target);
    /* RM要求EOPIE。屏蔽FLASH NVIC后轮询，防止EOP进入默认弱中断死循环。 */
    NVIC_DisableIRQ(FLASH_IRQn);
    write_register(&FLASH->CR, read_register(&FLASH->CR) | FLASH_CR_OPTSTRT | FLASH_CR_EOPIE);
#ifdef ATE430_HOST_TEST
    ATE430_IwdgHostProgramTrigger();
#else
    *(volatile uint32_t *)0x1FFF1B00UL = 0xFFFFFFFFUL;
    __DSB();
#endif
    if (wait_bits(&FLASH->SR, FLASH_BUSY, 0UL, keep_alive,
                  ATE_DIAG_STAGE_SAVE, ATE_DIAG_ERROR_TIMEOUT) == 0U)
    {
        goto finish;
    }
    if ((read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL ||
        (read_register(&FLASH->SR) & FLASH_SR_EOP) == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
        goto finish;
    }
    write_register(&FLASH->SR, FLASH_SR_EOP);
    ATE430_DiagStage(ATE_DIAG_STAGE_VERIFY_SAVE);
    /* RM 4.5.4：编后读OPTR1仍是旧加载值。不能拿新目标比较而误判失败。
     * 本轮只确认编程完成；新硬件模式在下一次POR后核对，恢复软件模式同理。
     * 不读权限未确认的物理Option页，不执行OBL_LAUNCH或软件复位。 */
    if (read_register(&FLASH->OPTR1) != loaded)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        goto finish;
    }
    passed = 1U;

finish:
    /* 停用本项EOP中断并重新锁定；异常不重试、不自动加载。 */
    write_register(&FLASH->CR, (read_register(&FLASH->CR) & ~FLASH_CR_EOPIE) |
                   FLASH_CR_LOCK | FLASH_CR_OPTLOCK);
    NVIC_ClearPendingIRQ(FLASH_IRQn);
    return passed;
}

static uint8_t arm_reset(uint8_t mode)
{
    uint32_t marker = (mode == 4U) ? ATE430_IWDG_MARKER_SOFTWARE : ATE430_IWDG_MARKER_HARDWARE;

    if (clock_on(0U) == 0U || marker_write(marker) == 0U || clear_reset_flags(0U) == 0U)
    {
        return ATE430_IWDG_FAILURE;
    }
    write_register(&DBGMCU->CR1, read_register(&DBGMCU->CR1) & ~DBGMCU_CR1_DBG_IWDG_STOP);
    if (mode == 4U)
    {
        write_register(&IWDG->KR, 0xCCCCUL);
    }
    /* 硬件模式禁止写CCCC；保留原PR0/RLR10，不加精确复位时间判限。 */
    if (watchdog_config(0UL, 10UL, 0U) == 0U)
    {
        return ATE430_IWDG_FAILURE;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_MONITOR);
    return ATE430_IWDG_WAIT_RESET;
}

uint8_t ATE430_IwdgRun(uint8_t mode)
{
    ATE430_DiagMark(ATE_DIAG_TEST_IWDG, (mode == 3U || mode == 4U) ? mode : 0U,
                    ATE_DIAG_STAGE_PARAMETERS);
    if (mode != 3U && mode != 4U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
        return ATE430_IWDG_FAILURE;
    }
    if ((ATE430_DiagRead() & 0xFFUL) != 0UL)
    {
        return ATE430_IWDG_FAILURE;
    }
    /* 集合接参前必须处于已加载的软件模式；硬件上电路径由EarlyBoot独立接管。 */
    if ((read_register(&FLASH->OPTR1) & FLASH_OPTR1_IWDG_SW) == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return ATE430_IWDG_FAILURE;
    }
    if ((read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
        return ATE430_IWDG_FAILURE;
    }
    if (mode == 4U)
    {
        return arm_reset(mode);
    }
    /* 03先编程但不启动软件看门狗。ATE重新上电加载硬件模式后，无需再发送。 */
    if (backup_access(0U) == 0U || marker_write(0UL) == 0U ||
        program_mode(0UL, 0U) == 0U)
    {
        return ATE430_IWDG_FAILURE;
    }
    return ATE430_IWDG_WAIT_POWER;
}

uint8_t ATE430_IwdgEarlyBoot(void)
{
    uint32_t cause = read_register(&RCC->CSR);
    uint32_t loaded = read_register(&FLASH->OPTR1);
    uint32_t previous = ATE430_DiagRead();
    uint32_t marker;
    uint32_t access_polls = ATE430_IWDG_POLL_LIMIT;
    uint8_t hardware = (loaded & FLASH_OPTR1_IWDG_SW) == 0UL;
    uint8_t reset = (cause & RCC_CSR_IWDGRSTF) != 0UL;
    uint8_t window_ok = 1U;

    /* 普通BOOT前先保存证据。恢复路径不读SystemCoreClock/g_ate_diag等普通RW/ZI。 */
    if (hardware != 0U || reset != 0U)
    {
        /* 初次硬件POR的SRAM不可信；预期IWDG复位的首错则应原样保留。 */
        if (reset == 0U || (previous >> 24U) != ATE_DIAG_TEST_IWDG)
        {
            ATE430_DiagBoot();
            ATE430_DiagMark(ATE_DIAG_TEST_IWDG, (hardware != 0U) ? 3U : 4U,
                            ATE_DIAG_STAGE_RESTORE);
        }
        if (reset != 0U)
        {
            window_ok = recovery_window();
        }
    }

    /* BKPDR只需PWREN/DBP，阶段采用非零写读；不为取证BDRST或重配RTC源。 */
    write_register(&RCC->APBENR4, read_register(&RCC->APBENR4) | RCC_APBENR4_PWREN);
    write_register(&PWR->CR1, read_register(&PWR->CR1) | PWR_CR1_DBP);
    /* DBP/PWREN可能跨总线延迟生效，不能只读一次就把正常续测判成访问失败。
     * 普通启动在这里还未写BOOT，轮询本身不覆盖ATE哨兵或前一阶段诊断。 */
    while ((read_register(&RCC->APBENR4) & RCC_APBENR4_PWREN) == 0UL ||
           (read_register(&PWR->CR1) & PWR_CR1_DBP) == 0UL)
    {
        if (hardware != 0U || reset != 0U)
        {
            feed();
        }
        if (access_polls == 0UL)
        {
            if (hardware == 0U && reset == 0U)
            {
                return ATE430_IWDG_NORMAL;
            }
            ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
            return ATE430_IWDG_FAILURE;
        }
        access_polls--;
    }
    if ((hardware != 0U || reset != 0U) && backup_clock(1U) == 0U)
    {
        return ATE430_IWDG_FAILURE;
    }
    marker = read_register(&RTC->BKPDR4);

    if (reset != 0U)
    {
        uint8_t mode = (hardware != 0U) ? 3U : 4U;
        uint32_t expected_marker = (hardware != 0U) ? ATE430_IWDG_MARKER_HARDWARE :
                                                    ATE430_IWDG_MARKER_SOFTWARE;
        uint32_t expected_diag = (0x15000000UL | ((uint32_t)mode << 16U) |
                                 ((uint32_t)ATE_DIAG_STAGE_MONITOR << 8U));

        if (window_ok == 0U || (ATE430_DiagRead() & 0xFFUL) != 0UL)
        {
            return ATE430_IWDG_FAILURE;
        }
        if (marker != expected_marker || previous != expected_diag ||
            (cause & RESET_OTHER) != 0UL)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
            return ATE430_IWDG_FAILURE;
        }
        ATE430_DiagStage(ATE_DIAG_STAGE_RESTORE_MODE);
        if ((read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL ||
            (hardware != 0U && program_mode(FLASH_OPTR1_IWDG_SW, 1U) == 0U))
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
            return ATE430_IWDG_FAILURE;
        }
        if (marker_write(0UL) == 0U || clear_reset_flags(1U) == 0U)
        {
            return ATE430_IWDG_FAILURE;
        }
        /* 阶段及已核对的粘滞原因一起消费。否则ATE下一项的NRST会携带旧IWDGRSTF，
         * 被误判为无阶段的看门狗复位；真正再次IWDG复位仍因无标记而失败。 */
        return (hardware != 0U) ? ATE430_IWDG_HARDWARE_PASS : ATE430_IWDG_SOFTWARE_PASS;
    }
    if (hardware != 0U)
    {
        /* RM规定POR/OBL加载。只接受本次POR，不把普通NRST当新选项已加载。 */
        if ((cause & RCC_CSR_PWRRSTF) == 0UL ||
            (read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL)
        {
            (void)recovery_window();
            ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
            return ATE430_IWDG_FAILURE;
        }
        ATE430_DiagMark(ATE_DIAG_TEST_IWDG, 3U, ATE_DIAG_STAGE_CONFIG);
        return arm_reset(3U);
    }
    if (marker == ATE430_IWDG_MARKER_SOFTWARE || marker == ATE430_IWDG_MARKER_HARDWARE)
    {
        /* 本轮阶段仍在但实际不是IWDG复位，不能回到握手覆盖证据。 */
        uint8_t mode = (marker == ATE430_IWDG_MARKER_SOFTWARE) ? 4U : 3U;
        if ((cause & RCC_CSR_PWRRSTF) != 0UL ||
            (previous & 0xFFFF0000UL) != (0x15000000UL | ((uint32_t)mode << 16U)))
        {
            ATE430_DiagBoot();
        }
        ATE430_DiagMark(ATE_DIAG_TEST_IWDG, mode, ATE_DIAG_STAGE_RESTORE);
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return ATE430_IWDG_FAILURE;
    }
    /* 恢复软件模式的最后一次POR必须正确加载，不能以OPTVERR后的回退值
     * 看起来是软件模式，就进入普通握手并掩盖选项加载失败。 */
    if ((read_register(&FLASH->SR) & FLASH_ERRORS) != 0UL)
    {
        ATE430_DiagBoot();
        ATE430_DiagMark(ATE_DIAG_TEST_FRAMEWORK, 0U, ATE_DIAG_STAGE_CONFIG);
        ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
        return ATE430_IWDG_FAILURE;
    }
    return ATE430_IWDG_NORMAL;
}

void ATE430_IwdgHold(uint8_t action)
{
    if (action == ATE430_IWDG_SOFTWARE_PASS || action == ATE430_IWDG_HARDWARE_PASS)
    {
        ATE430_DiagStage(ATE_DIAG_STAGE_COMPLETE);
        if (action == ATE430_IWDG_HARDWARE_PASS)
        {
            ATE430_ResultPublishIwdgHardware();
        }
        else
        {
            ATE430_ResultPublishPass();
        }
    }
#ifdef ATE430_HOST_TEST
    ATE430_IwdgHostHold(action);
#else
    __disable_irq();
    for (;;)
    {
        if (action != ATE430_IWDG_WAIT_RESET)
        {
            /* 不写CCCC，尚未启动时AAAA无启动作用；失败/恢复窗口持续喂狗。 */
            feed();
        }
    }
#endif
}
