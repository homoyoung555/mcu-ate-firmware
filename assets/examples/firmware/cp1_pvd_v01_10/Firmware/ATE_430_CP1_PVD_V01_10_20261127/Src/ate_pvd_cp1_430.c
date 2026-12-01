#include "ate_board_430.h"
#include "ate_cp1_430.h"

#if ATE430_RESULT_ROUTE != ATE430_RESULT_CP_PD10_PC1 || ATE430_CP1_FIXED_CONFIG != 1
#error "CP1 PVD requires the fixed PD10/PC1 collection target"
#endif

/* PCD102 PWR表：PVD_FLTEN[8]、PVD_FLT_CTRL[11:9]。
 * 与CP3 PVD保持同一模拟配置：不开数字滤波、不锁PVDL，不在软件里判模拟PASS。
 */
#define PVD_FILTER_ENABLE  (1UL << 8U)
#define PVD_FILTER_CONTROL (7UL << 9U)
#define PD10               (1UL << 10U)
#define PC1                (1UL << 1U)

static uint8_t fail(uint8_t code)
{
    ATE430_DiagFail(code);
    return 0U;
}

static uint8_t wait_us(uint32_t us)
{
    uint16_t start = (uint16_t)TIM3->CNT;
    uint32_t polls = 10000UL;
    while ((uint16_t)((uint16_t)TIM3->CNT - start) < us)
    {
        if (polls-- == 0UL) { return fail(ATE_DIAG_ERROR_SYNC_TIMEOUT); }
    }
    return 1U;
}

static void output_state(uint32_t high)
{
    /* 一次读到的PVDO同时用于两脚，避免分别读取时跨过模拟翻转点。
     * 跨端口BSRR仍有很短的先后差，ATE应在每个电压点建立后稳定比较。
     */
    GPIOC->BSRR = high != 0UL ? PC1 : (PC1 << 16U);
    GPIOD->BSRR = high != 0UL ? PD10 : (PD10 << 16U);
}

uint8_t ATE430_Cp1PvdRun(void)
{
    uint8_t level = ATE_ReceiveByte();
    uint32_t expected;
    uint16_t start;
    uint32_t polls;

    ATE430_DiagMark(ATE_DIAG_TEST_PVD, level, ATE_DIAG_STAGE_PARAMETERS);
    /* 数据收集开放全部合法1..7档；0档不当作有效PVD配置。
     * 最后一个档位字节由原接收器完成帧尾等待；ATE必须随即释放PD10强驱。
     */
    if ((ATE430_DiagRead() & 0xFFUL) != 0UL) { return 0U; }
    if (level < 1U || level > 7U) { return fail(ATE_DIAG_ERROR_PARAMETER); }
    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE) { return 0U; }

    RCC->APBENR1 |= RCC_APBENR1_TIM3EN;
    (void)RCC->APBENR1;
    TIM3->CR1 = 0UL;
    TIM3->DIER = 0UL;
    TIM3->PSC = SystemCoreClock / 1000000UL - 1UL;
    TIM3->ARR = 0xFFFFUL;
    TIM3->CNT = 0UL;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR = 0UL;
    TIM3->CR1 = TIM_CR1_CEN | TIM_CR1_URS;

    RCC->APBENR4 |= RCC_APBENR4_PWREN | RCC_APBENR4_SYSCFGEN;
    (void)RCC->APBENR4;
    if ((SYSCFG->CFGR[1] & SYSCFG_CFGR2_PVDL) != 0UL)
    {
        return fail(ATE_DIAG_ERROR_RESOURCE);
    }
    PWR->CR2 &= ~PWR_CR2_PVDE;
    expected = (PWR->CR2 & ~(PWR_CR2_PVDT | PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)) |
               ((uint32_t)level << PWR_CR2_PVDT_Pos) | PWR_CR2_PVDE;
    PWR->CR2 = expected;
    if ((PWR->CR2 & (PWR_CR2_PVDE | PWR_CR2_PVDT | PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)) !=
        (expected & (PWR_CR2_PVDE | PWR_CR2_PVDT | PVD_FILTER_ENABLE | PVD_FILTER_CONTROL)))
    {
        return fail(ATE_DIAG_ERROR_MISMATCH);
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    if (wait_us(100UL) == 0U) { return 0U; } /* 与原CP3一致的初次建立候选时间。 */

    RCC->AHBENR2 |= RCC_AHBENR2_GPIOCEN | RCC_AHBENR2_GPIODEN;
    (void)RCC->AHBENR2;
    start = (uint16_t)TIM3->CNT;
    polls = 10000UL;
    /* 不接管仍为高的发送脚；有限等待失败则保留输入，不制造输出。
     * 输入读到低无法识别ATE是否还在强制低，所以机台释放动作仍必须执行。
     */
    while ((GPIOD->IDR & PD10) != 0UL)
    {
        if ((uint16_t)((uint16_t)TIM3->CNT - start) >= 1000U || polls-- == 0UL)
        {
            return fail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
    }
    if ((ATE430_DiagRead() & 0xFFUL) != 0UL) { return 0U; }

    /* 已收完本次完整帧，不再接收下一档；按原集合每档重新上电。
     * 先预置当前真实PVDO，PC1先接管，PD10最后接管。PD7/8/9和PE3/5不动。
     */
    __disable_irq();
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->DIER = 0UL;
    NVIC_DisableIRQ(TIM2_IRQn);
    output_state(PWR->SR & PWR_SR_PVDO);
    GPIOC->OTYPER &= ~PC1;
    GPIOD->OTYPER &= ~PD10;
    GPIOC->PUPDR &= ~(3UL << 2U);
    GPIOD->PUPDR &= ~(3UL << 20U);
    GPIOC->OSPEEDR &= ~(3UL << 2U);
    GPIOD->OSPEEDR &= ~(3UL << 20U);
    ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
    __DSB();
    MODIFY_REG(GPIOC->MODER, 3UL << 2U, 1UL << 2U);
    __DSB();
    MODIFY_REG(GPIOD->MODER, 3UL << 20U, 1UL << 20U);
    TIM3->CR1 &= ~TIM_CR1_CEN;
    while (1)
    {
        /* HH=低于阈值、LL=高于阈值；持续跟随，不锁存PASS、不提前退出。
         * 不做平均、去抖或软件阈值搜索，ATE独立记录下降和上升翻转电压。
         */
        output_state(PWR->SR & PWR_SR_PVDO);
    }
}
