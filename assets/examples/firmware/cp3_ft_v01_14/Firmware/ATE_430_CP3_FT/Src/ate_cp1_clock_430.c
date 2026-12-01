#include "ate_board_430.h"
#include "ate_cp1_430.h"

/* 只接受参数接收结束后的HSI系统时钟。升频完成后保持测试，
 * 由ATE复位/重新上电进入下一项，不调用会先降latency的公共SetClock。 */
static uint8_t pll_clock(uint32_t mhz, uint8_t boost, uint8_t hsi,
                         uint32_t multiplier, uint32_t latency)
{
    if ((RCC->CFGR1 & RCC_CFGR1_SWS) != RCC_CFGR1_SWS_HSISYS)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return 0U;
    }
    TIM2->CR1 &= ~TIM_CR1_CEN;
    NVIC_DisableIRQ(TIM2_IRQn);
    if (ATE_PlatformSetClock(hsi) != ATE_ERROR_NONE)
    {
        return 0U;
    }
    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    MODIFY_REG(PWR->CR1, PWR_CR1_MR_VSEL, boost != 0U ? PWR_CR1_MR_VSEL : 0UL);
    if (ATE430_WaitRegister(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY,
                            ATE430_CLOCK_POLL_LIMIT, ATE_DIAG_STAGE_CONFIG,
                            ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    /* RM的ACR高位保留，不能使用旧头文件中预取/缓存的历史定义。
     * 先增加等待周期，再升频；实际缓存开关在CACHE模块。 */
    FLASH->ACR = latency;
    __DSB();
    __ISB();
    if ((FLASH->ACR & FLASH_ACR_LATENCY) != latency)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    RCC->CR &= ~RCC_CR_PLLON;
    if (ATE430_WaitRegister(&RCC->CR, RCC_CR_PLLRDY, 0UL,
                            ATE430_CLOCK_POLL_LIMIT, ATE_DIAG_STAGE_CLOCK_READY,
                            ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    MODIFY_REG(RCC->PLLCFGR1, RCC_PLLCFGR1_PLLSRC | RCC_PLLCFGR1_PLLMUL |
               RCC_PLLCFGR1_PLL_PREDIV, (multiplier - 2UL) << RCC_PLLCFGR1_PLLMUL_Pos);
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1,
               5UL << RCC_CFGR1_PPRE1_Pos);
    MODIFY_REG(RCC->CFGR2, RCC_CFGR2_PPRE2 | RCC_CFGR2_PPRE3,
               (5UL << RCC_CFGR2_PPRE2_Pos) | (5UL << RCC_CFGR2_PPRE3_Pos));
    RCC->CR |= RCC_CR_PLLON;
    if (ATE430_WaitRegister(&RCC->CR, RCC_CR_PLLRDY, RCC_CR_PLLRDY,
                            ATE430_CLOCK_POLL_LIMIT, ATE_DIAG_STAGE_CLOCK_READY,
                            ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_SW, RCC_CFGR1_SW_PLL);
    if (ATE430_WaitRegister(&RCC->CFGR1, RCC_CFGR1_SWS, RCC_CFGR1_SWS_PLL,
                            ATE430_CLOCK_POLL_LIMIT, ATE_DIAG_STAGE_CLOCK_READY,
                            ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    SystemCoreClock = mhz * 1000000UL;
    return 1U;
}

uint8_t ATE430_Cp1Clock(uint32_t mhz, uint8_t boost)
{
    /* 原Flash/RWW条件保持：144 Normal、160 Normal、192 Boost。 */
    if (mhz == 144UL && boost == 0U)
    {
        return pll_clock(mhz, boost, 4U, 3UL, 5UL);
    }
    if (mhz == 160UL && boost == 0U)
    {
        return pll_clock(mhz, boost, 2U, 10UL, 6UL);
    }
    if (mhz == 192UL && boost == 1U)
    {
        return pll_clock(mhz, boost, 2U, 12UL, 7UL);
    }
    ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
    return 0U;
}

uint8_t ATE430_PowerRunClock(uint8_t boost)
{
    /* 2026-11-02用户指定MR RUN条件；256MHz/latency9沿更新SPEC。
     * HSI16分别PLL×12/×16，AHB/1，三路APB沿用/4。
     * ACR只写LATENCY，先读回确认，再等PLL锁定和SWS切换完成。 */
    if (boost == 0U)
    {
        return pll_clock(192UL, 0U, 2U, 12UL, 7UL);
    }
    if (boost == 1U)
    {
        return pll_clock(256UL, 1U, 2U, 16UL, 9UL);
    }
    ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
    return 0U;
}

uint8_t ATE430_AdcClock64(void)
{
    /* 外部ADC正式条件：HSI16×4=PLL64；先设Normal和latency2再升频。
     * AHB64/APB16；ADC另选异步PLL64、PRESC=/1，不把PCLK16误报为64。 */
    return pll_clock(64UL, 0U, 2U, 4UL, 2UL);
}
