#include "ate_stage430.h"

/* PWR寄存器列表CR2!PVD_FLTEN[8]、PVD_FLT_CTRL[11:9]。
 * 当前SDK未命名这两个字段；模拟阈值观察关闭数字滤波，不移动翻转点。 */
#define PVD_FILTER_ENABLE       (1UL << 8U)
#define PVD_FILTER_CONTROL      (7UL << 9U)
#define PVD_OUTPUT_MASK         ((1UL << 3U) | (1UL << 5U))
#define PVD_OUTPUT_MODE_MASK    ((3UL << 6U) | (3UL << 10U))
#define PVD_OUTPUT_MODE_VALUE   ((1UL << 6U) | (1UL << 10U))

static uint32_t pvd_output_value(void)
{
    /* 低于阈值PVDO=1 -> PE3/PE5=HH；高于阈值PVDO=0 -> LL。
     * 这是ATE扫压的观测量，两种状态均不代表CPU判定的PASS/FAIL。 */
    return (PWR->SR & PWR_SR_PVDO) != 0UL ?
           PVD_OUTPUT_MASK : (PVD_OUTPUT_MASK << 16U);
}

uint8_t ATE430_PvdRun(void)
{
    uint8_t level = ATE_ReceiveByte();
    uint16_t start;
    uint32_t expected;
    uint32_t polls = 10000UL;

    ATE430_DiagMark(ATE_DIAG_TEST_PVD, level, ATE_DIAG_STAGE_PARAMETERS);
    /* 430 SDK开放1..7，0档被注释。仅校验档位编码；电压Target由ATE规格决定。 */
    if (level < 1U || level > 7U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE)
    {
        return 0U;
    }
    ATE430_StageTimerStart();
    RCC->APBENR4 |= RCC_APBENR4_PWREN | RCC_APBENR4_SYSCFGEN;
    (void)RCC->APBENR4;
    /* 旧420例程写CFGR2 bit2是PVDL不可逆锁，不是PVD使能。
     * 已被锁定不能安全切档，返回资源冲突；本测试绝不置该锁。 */
    if ((SYSCFG->CFGR[1] & SYSCFG_CFGR2_PVDL) != 0UL)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_RESOURCE);
    }
    PWR->CR2 &= ~PWR_CR2_PVDE;
    expected = (PWR->CR2 & ~(PWR_CR2_PVDT | PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)) |
               ((uint32_t)level << PWR_CR2_PVDT_Pos) | PWR_CR2_PVDE;
    PWR->CR2 = expected;
    if ((PWR->CR2 & (PWR_CR2_PVDE | PWR_CR2_PVDT |
                    PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)) !=
        (expected & (PWR_CR2_PVDE | PWR_CR2_PVDT |
                     PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)))
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_MISMATCH);
    }

    /* 初次使能预留100us候选稳定时间，不等某个PVDO电平。
     * TIM3独立计时；计数器故障有轮询保护，不把它当稳定完成。 */
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    start = (uint16_t)TIM3->CNT;
    while ((uint16_t)((uint16_t)TIM3->CNT - start) < 100U)
    {
        if (polls == 0UL)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
        polls--;
    }

    RCC->AHBENR2 |= RCC_AHBENR2_GPIOEEN;
    (void)RCC->AHBENR2;
    /* 到此仍保留真实SWD口；预装当前PVDO后再接管，避免固定HH冒充就绪。
     * 本项按用户要求使用PE3/PE5烧录脚，接管后不保证无复位读诊断。 */
    GPIOE->BSRR = pvd_output_value();
    GPIOE->OTYPER &= ~PVD_OUTPUT_MASK;
    GPIOE->PUPDR &= ~PVD_OUTPUT_MODE_MASK;
    GPIOE->OSPEEDR &= ~PVD_OUTPUT_MODE_MASK;
    ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
    MODIFY_REG(GPIOE->MODER, PVD_OUTPUT_MODE_MASK, PVD_OUTPUT_MODE_VALUE);
    while (1)
    {
        GPIOE->BSRR = pvd_output_value();
    }
}
