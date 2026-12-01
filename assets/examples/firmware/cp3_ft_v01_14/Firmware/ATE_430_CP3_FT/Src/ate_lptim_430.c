#include "ate_stage430.h"

static volatile uint8_t lptim_armed;
static volatile uint8_t lptim_seen;

static void stop_lptim(void)
{
    NVIC_DisableIRQ(LPTIM_IRQn);
    lptim_armed = 0U;
    LPTIM->CR = 0UL;
    LPTIM->IER = 0UL;
    EXTI->IMR &= ~(1UL << 26U);
}

uint8_t ATE430_LptimRun(void)
{
    uint16_t start;
    uint32_t polls = ATE430_CLOCK_POLL_LIMIT;
    /* 沿用旧16的一字节启动参数。原实现不限定其数值，推荐仍发01；
     * 先收完整参数再初始化，ATE无需在16和01之间额外等待10ms。 */
    (void)ATE_ReceiveByte();
    ATE430_DiagMark(ATE_DIAG_TEST_LPTIM, 0U, ATE_DIAG_STAGE_CONFIG);
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE)
    {
        return 0U;
    }
    ATE430_StageTimerStart();
    lptim_armed = 0U;
    lptim_seen = 0U;
    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    (void)RCC->APBENR4;
    PWR->CR1 |= PWR_CR1_DBP;
    if (ATE430_StageWait(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP,
                         1000UL, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    RCC->BDCR |= RCC_BDCR_LSION;
    if (ATE430_StageWait(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY,
                         10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    RCC->APBENR2 |= RCC_APBENR2_LPTIMEN;
    (void)RCC->APBENR2;
    RCC->APBRSTR2 |= RCC_APBRSTR2_LPTIMRST;
    RCC->APBRSTR2 &= ~RCC_APBRSTR2_LPTIMRST;
    MODIFY_REG(RCC->CCIPR2, RCC_CCIPR2_LPTIMSEL, RCC_CCIPR2_LPTIMSEL_0);
    NVIC_DisableIRQ(LPTIM_IRQn);
    LPTIM->CR = 0UL;
    /* RM26：IER禁用状态写；CFGR一次写完整配置，内部LSI、/2、软件单次。 */
    LPTIM->IER = LPTIM_IER_ARRMIE;
    LPTIM->CFGR = LPTIM_CFGR_PRESC_0;
    LPTIM->OR = 0UL;
    LPTIM->ICR = 0x7FUL;
    LPTIM->CR = LPTIM_CR_ENABLE;
    LPTIM->ARR = 30UL;
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    if (ATE430_StageWait(&LPTIM->ISR, LPTIM_ISR_ARROK, LPTIM_ISR_ARROK,
                         10000UL, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        stop_lptim();
        return 0U;
    }
    LPTIM->ICR = LPTIM_ICR_ARROKCF | LPTIM_ICR_ARRMCF;
    if (ATE430_StageWait(&LPTIM->ISR, LPTIM_ISR_ARROK | LPTIM_ISR_ARRM, 0UL,
                         1000UL, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        stop_lptim();
        return 0U;
    }
    /* 430 RM的内部LPTIM线为26，SDK旧示例EXTI24实际是I2C，不能复制。 */
    EXTI->PR = 1UL << 26U;
    EXTI->RTSR |= 1UL << 26U;
    EXTI->IMR |= 1UL << 26U;
    NVIC_ClearPendingIRQ(LPTIM_IRQn);
    NVIC_SetPriority(LPTIM_IRQn, 1U);
    lptim_armed = 1U;
    __DMB();
    NVIC_EnableIRQ(LPTIM_IRQn);
    start = (uint16_t)TIM3->CNT;
    ATE430_DiagStage(ATE_DIAG_STAGE_OPERATION);
    LPTIM->CR |= LPTIM_CR_SNGSTRT;
    while (lptim_seen == 0U)
    {
        if (ATE430_StageExpired(start, 20000UL, &polls) != 0U)
        {
            stop_lptim();
            return ATE430_StageFail(ATE_DIAG_ERROR_TIMEOUT);
        }
    }
    stop_lptim();
    return 1U;
}

void LPTIM_IRQHandler(void)
{
    if ((LPTIM->ISR & LPTIM->IER & LPTIM_ISR_ARRM) != 0UL)
    {
        LPTIM->ICR = LPTIM_ICR_ARRMCF;
        EXTI->PR = 1UL << 26U;
        if (lptim_armed != 0U)
        {
            lptim_armed = 0U;
            lptim_seen = 1U;
        }
    }
}
