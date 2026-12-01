#include "ate_hsi_startup_430.h"

/* 两路同一TIM3捕获：CH1记录独立GPIO唤醒沿，CH2记录100kHz参考。
 * DMA在睡前武装，醒后先取证再恢复；不依赖Flash恢复后CPU及时读到CCR。
 * 硬件门控/同步器的Stop重启时序仍须本HEX机台验证，模型不证明硅片边界。 */
static volatile uint16_t startup_wake;
static volatile uint16_t startup_reference[ATE430_HSI_CAPTURE_COUNT];
static uint8_t dma_error(void);

typedef struct
{
    GPIO_TypeDef *gpio;
    uint8_t port;
    uint8_t pin;
    uint8_t af;
} StartupPin;

/* IOMUX v1.7.4：L=AF0，P=AF4，Q=AF5，S=AF7，T=AF8。
 * 不把旧420的PA7/TIM3_CH2、PA0固定唤醒移植到当前芯片。 */
static uint8_t pin_route(uint8_t encoded, uint8_t *af)
{
    switch (encoded)
    {
        case 0x01U: *af = 5U; return 1U; /* PA1 */
        case 0x16U: *af = 7U; return 1U; /* PB6 */
        case 0x24U: *af = 4U; return 1U; /* PC4 */
        case 0x34U: *af = 8U; return 1U; /* PD4 */
        case 0x37U: *af = 4U; return 1U; /* PD7 */
        case 0x46U: *af = 4U; return 1U; /* PE6 */
        case 0x25U: *af = 4U; return 2U; /* PC5 */
        case 0x35U: *af = 8U; return 2U; /* PD5 */
        case 0x38U: *af = 4U; return 2U; /* PD8 */
        default: return 0U;
    }
}

static void select_pin(StartupPin *out, uint8_t encoded, uint8_t af)
{
    out->port = encoded >> 4U;
    out->pin = encoded & 15U;
    out->gpio = (GPIO_TypeDef *)(GPIOA_BASE + (uint32_t)out->port * 0x400UL);
    out->af = af;
}

static uint8_t choose_pins(StartupPin *wake, StartupPin *reference)
{
    uint8_t port;
    uint8_t pin;
    uint8_t wake_count = 0U;
    uint8_t reference_count = 0U;
    /* FT只描述可用脚，其他ADC/GPIO脚不再造成HSI资源错误。
     * 本case首选已给ATE流程的PC4唤醒+PC5参考，发01 0F 判限即可。
     * 未具备该对时，仅兼容唯一的一对合法CH1/CH2，不猜多组候选。 */
    if ((g_ate_diag.selected_masks[2] & 0x0030U) == 0x0030U &&
        ATE430_StagePinAllowed(2U, 4U) != 0U &&
        ATE430_StagePinAllowed(2U, 5U) != 0U)
    {
        select_pin(wake, 0x24U, 4U);
        select_pin(reference, 0x25U, 4U);
        return 1U;
    }
    for (port = 0U; port < 6U; port++)
    {
        for (pin = 0U; pin < 16U; pin++)
        {
            uint8_t af;
            uint8_t role;
            uint8_t encoded = (uint8_t)((port << 4U) | pin);
            if ((g_ate_diag.selected_masks[port] & (1UL << pin)) == 0UL ||
                ATE430_StagePinAllowed(port, pin) == 0U) { continue; }
            role = pin_route(encoded, &af);
            if (role == 1U)
            {
                wake_count++;
                select_pin(wake, encoded, af);
            }
            else if (role == 2U)
            {
                reference_count++;
                select_pin(reference, encoded, af);
            }
        }
    }
    return (wake_count == 1U && reference_count == 1U) ? 1U :
           ATE430_StageFail(ATE_DIAG_ERROR_RESOURCE);
}

static void configure_pin(const StartupPin *p)
{
    RCC->AHBENR2 |= 1UL << p->port;
    (void)RCC->AHBENR2;
    MODIFY_REG(p->gpio->PUPDR, 3UL << (2U * p->pin), 0UL);
    MODIFY_REG(p->gpio->AFR[p->pin >> 3U], 15UL << ((p->pin & 7U) * 4U),
               (uint32_t)p->af << ((p->pin & 7U) * 4U));
    MODIFY_REG(p->gpio->MODER, 3UL << (2U * p->pin), 2UL << (2U * p->pin));
}

static uint8_t expired(uint16_t start, uint32_t *polls)
{
    if ((uint16_t)((uint16_t)TIM2->CNT - start) >= 1000U || *polls == 0UL)
    {
        return 1U;
    }
    (*polls)--;
    return 0U;
}

static uint8_t wait_register(volatile const uint32_t *reg, uint32_t mask,
                              uint32_t expected)
{
    uint16_t start = (uint16_t)TIM2->CNT;
    uint32_t polls = 10000UL;
    while ((*reg & mask) != expected)
    {
        if (expired(start, &polls) != 0U)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
    }
    return 1U;
}

static uint8_t reference_precheck(uint8_t range)
{
    uint8_t i;
    uint16_t start = (uint16_t)TIM2->CNT;
    uint32_t polls = 10000UL;
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    /* DMA保存前4沿，第5次传输提供提交余量。CPU无需在10us内读走CCR。 */
    while (DMA1_Channel2->CNDTR > ATE430_HSI_CAPTURE_COUNT - 5U)
    {
        if (dma_error() != 0U || (TIM3->SR & TIM_SR_CC2OF) != 0UL)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_LOST_SAMPLE);
        }
        if (expired(start, &polls) != 0U)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_TIMEOUT);
        }
    }
    if (dma_error() != 0U || (TIM3->SR & TIM_SR_CC2OF) != 0UL)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_LOST_SAMPLE);
    }
    __DMB();
    for (i = 0U; i < 3U; i++)
    {
        uint16_t delta = (uint16_t)(startup_reference[i + 1U] - startup_reference[i]);
        if (delta < 80U - range || delta > 80U + range)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_MISMATCH);
        }
    }
    return 1U;
}

static uint8_t low_counter_read(uint16_t *value)
{
    uint16_t previous = (uint16_t)LPTIM->CNT;
    uint16_t start = (uint16_t)TIM2->CNT;
    uint32_t polls = 10000UL;
    for (;;)
    {
        uint16_t current = (uint16_t)LPTIM->CNT;
        if (current == previous) { *value = current; return 1U; }
        previous = current;
        if (expired(start, &polls) != 0U)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
    }
}

static uint8_t start_sleep_witness(void)
{
    uint16_t low_before;
    uint16_t low_after;
    uint16_t active_before;
    uint16_t active_us;
    uint32_t polls = 10000UL;
    PWR->CR1 |= PWR_CR1_DBP;
    if (wait_register(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP) == 0U) { return 0U; }
    RCC->BDCR |= RCC_BDCR_LSION;
    if (wait_register(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY) == 0U) { return 0U; }
    RCC->APBENR2 |= RCC_APBENR2_LPTIMEN;
    RCC->APBRSTR2 |= RCC_APBRSTR2_LPTIMRST;
    RCC->APBRSTR2 &= ~RCC_APBRSTR2_LPTIMRST;
    MODIFY_REG(RCC->CCIPR2, RCC_CCIPR2_LPTIMSEL, RCC_CCIPR2_LPTIMSEL_0);
    NVIC_DisableIRQ(LPTIM_IRQn);
    LPTIM->CR = 0UL;
    LPTIM->IER = 0UL; /* 只计时，不配置LPTIM内部EXTI/中断唤醒。 */
    LPTIM->CFGR = 0UL; /* LSI /1，软件连续计数。 */
    LPTIM->OR = 0UL;
    LPTIM->ICR = 0x7FUL;
    LPTIM->CR = LPTIM_CR_ENABLE;
    LPTIM->ARR = 0xFFFFUL;
    if (wait_register(&LPTIM->ISR, LPTIM_ISR_ARROK, LPTIM_ISR_ARROK) == 0U) { return 0U; }
    LPTIM->ICR = LPTIM_ICR_ARROKCF;
    LPTIM->CR |= LPTIM_CR_CNTSTRT;
    active_before = (uint16_t)TIM2->CNT;
    if (low_counter_read(&low_before) == 0U) { return 0U; }
    while ((uint16_t)((uint16_t)TIM2->CNT - active_before) < 200U)
    {
        if (expired(active_before, &polls) != 0U) { return ATE430_StageFail(ATE_DIAG_ERROR_TIMEOUT); }
    }
    if (low_counter_read(&low_after) == 0U) { return 0U; }
    active_us = (uint16_t)((uint16_t)TIM2->CNT - active_before);
    /* 先核对独立时基确实走动且远慢于1MHz；不是增加LSI量产判限。
     * 读LPTIM的区间被TIM2读取包住，读同步/CPU执行时间只使判据更保守。 */
    if ((uint16_t)(low_after - low_before) == 0U ||
        (uint32_t)(uint16_t)(low_after - low_before) * 8UL > (uint32_t)active_us + 32UL)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
    }
    return 1U;
}

__attribute__((noinline)) uint8_t ATE430_HsiStartupStopped(uint16_t low_ticks, uint16_t active_us)
{
    /* 低速计数继续而TIM2停钟，才可能满足此不等式。最少8个LSI计数
     * （标称约244us）用于排除同步量化/仅消耗已挂起事件的WFE返回。
     * 这证明时钟暂停，不替代ATE对实际Stop1电流及硅片时钟域的验证。 */
    return low_ticks >= 8U && active_us < 50000U &&
           (uint32_t)low_ticks * 4UL > (uint32_t)active_us + 16UL ? 1U : 0U;
}

__attribute__((noinline)) uint8_t ATE430_HsiStartupWindow(volatile const uint16_t *samples, uint8_t count,
                               uint8_t before_sleep, uint16_t wake, uint8_t range)
{
    uint8_t i;
    uint8_t first = 0xFFU;
    if (count >= ATE430_HSI_CAPTURE_COUNT || before_sleep > count ||
        (range != 12U && range != 16U && range != 20U))
    {
        return ATE430_HSI_WINDOW_COVERAGE;
    }
    for (i = 0U; i < count; i++)
    {
        int16_t relative = (int16_t)(uint16_t)(samples[i] - wake);
        /* SPEC只判C1..C4形成的3周期。后续数据不延长测试窗口；
         * 第五沿仅用传输数量证明前4次DMA已有提交余量，不检查它的周期。 */
        if (first != 0xFFU && i > first + 3U) { break; }
        /* 不再任意拒绝前后4tick：相邻但不同tick的沿按时间顺序判断。
         * 恰好同tick仍无法区分先后，报覆盖错误而不跳过后重挑窗口。
         * 已由before_sleep确认的睡前样本不参与这种边界歧义判断。 */
        if (i >= before_sleep && relative == 0)
        {
            return ATE430_HSI_WINDOW_COVERAGE;
        }
        if (i != 0U)
        {
            uint16_t distance = (uint16_t)(samples[i] - samples[i - 1U]);
            if (distance == 0U || distance >= 0x8000U)
            {
                return ATE430_HSI_WINDOW_COVERAGE;
            }
        }
        if (relative > 0 && first == 0xFFU) { first = i; }
        if (i < before_sleep && relative > 0)
        {
            return ATE430_HSI_WINDOW_COVERAGE;
        }
    }
    /* 额外第五沿仅作DMA提交余量，不用于替换C1..C4或重新挑窗口。 */
    if (first == 0xFFU || (uint16_t)first + 5U > count)
    {
        return ATE430_HSI_WINDOW_WAIT;
    }
    for (i = first; i < first + 3U; i++)
    {
        uint16_t delta = (uint16_t)(samples[i + 1U] - samples[i]);
        /* DIAG-CODES-001：0F的SS=当前第1/2/3完整周期，容差看ATE发送日志。 */
        ATE430_DiagMark(ATE_DIAG_TEST_HSI_STARTUP, (uint8_t)(i - first + 1U),
                        ATE_DIAG_STAGE_MONITOR);
        if (delta < 80U - range || delta > 80U + range)
        {
            return ATE430_HSI_WINDOW_RANGE;
        }
    }
    return ATE430_HSI_WINDOW_PASS;
}

static void stop_capture(void)
{
    TIM3->DIER = 0UL;
    TIM3->CCER = 0UL;
    TIM3->CR1 = 0UL;
    DMA1_Channel1->CCR &= ~DMA_CCR_EN;
    DMA1_Channel2->CCR &= ~DMA_CCR_EN;
    __DSB();
}

static uint8_t dma_error(void)
{
    return (DMA1->ISR & (DMA_ISR_TEIF1 | DMA_ISR_TEIF2)) != 0UL ? 1U : 0U;
}

uint8_t ATE430_HsiStartupRun(void)
{
    StartupPin wake;
    StartupPin reference;
    uint8_t range = ATE_ReceiveByte();
    uint8_t before_sleep;
    uint8_t result = 0U;
    uint32_t wake_mask;
    uint32_t irq_mask;
    uint32_t polls;
    uint16_t start;
    uint16_t witness_low_before;
    uint16_t witness_low_after;
    uint16_t witness_active_before;
    uint16_t witness_active_after;

    ATE430_DiagMark(ATE_DIAG_TEST_HSI_STARTUP, 0U, ATE_DIAG_STAGE_PARAMETERS);
    if (range != 12U && range != 16U && range != 20U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    if (choose_pins(&wake, &reference) == 0U) { return 0U; }
    if ((FLASH->OPTR1 & FLASH_OPTR1_NRST_STOP) == 0UL)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_RESOURCE);
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE) { return 0U; }
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1, 0UL);
    MODIFY_REG(RCC->CFGR2, RCC_CFGR2_PPRE2 | RCC_CFGR2_PPRE3, 0UL);
    irq_mask = __get_PRIMASK();
    __disable_irq();
    SysTick->CTRL = 0UL;
    NVIC_DisableIRQ(TIM2_IRQn);
    NVIC_DisableIRQ(TIM3_IRQn);
    NVIC_DisableIRQ(DMA1_Channel1_IRQn);
    NVIC_DisableIRQ(DMA1_Channel2_IRQn);
    RCC->APBENR1 |= RCC_APBENR1_TIM2EN | RCC_APBENR1_TIM3EN;
    RCC->APBENR4 |= RCC_APBENR4_PWREN | RCC_APBENR4_SYSCFGEN;
    RCC->AHBENR1 |= RCC_AHBENR1_DMA1EN;
    (void)RCC->AHBENR1;
    DMA1_Channel1->CCR = 0UL;
    DMA1_Channel2->CCR = 0UL;
    TIM2->CR1 = 0UL;
    TIM2->DIER = 0UL;
    TIM2->PSC = 7UL;
    TIM2->ARR = 0xFFFFUL;
    TIM2->CNT = 0UL;
    TIM2->EGR = TIM_EGR_UG;
    TIM2->SR = 0UL;
    TIM2->CR1 = TIM_CR1_CEN | TIM_CR1_URS;
    EXTI->IMR = 0UL;
    EXTI->EMR = 0UL;
    EXTI->RTSR = 0UL;
    EXTI->FTSR = 0UL;
    EXTI->PR = 0x0FFFFFFFUL;
    PWR->CR3 &= ~(PWR_CR3_EWUP | PWR_CR3_RRS);
    PWR->SCR = PWR_SCR_CSBF | PWR_SCR_CWUF;
    /* MR活动态8MHz，睡眠才切LPR Stop1；不先进入1MHz LPRUN，避免首周期只数10。
     * 不修改隐藏LPR Trim/电压，保持SPEC的默认00档。 */
    MODIFY_REG(PWR->CR1, PWR_CR1_MR_VSEL | PWR_CR1_LPMS_ACTIVE |
               PWR_CR1_VR_MODE_SLP | PWR_CR1_LPMS_SLP, PWR_CR1_VR_MODE_SLP_STOP1);
    if (wait_register(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY) == 0U) { goto cleanup; }
    if (start_sleep_witness() == 0U) { goto cleanup; }
    configure_pin(&wake);
    configure_pin(&reference);
    wake_mask = 1UL << wake.pin;
    if ((wake.gpio->IDR & wake_mask) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        goto cleanup;
    }
    MODIFY_REG(SYSCFG->EXTICR[wake.pin >> 2U], 7UL << ((wake.pin & 3U) * 4U),
               (uint32_t)wake.port << ((wake.pin & 3U) * 4U));
    RCC->APBRSTR1 |= RCC_APBRSTR1_TIM3RST;
    RCC->APBRSTR1 &= ~RCC_APBRSTR1_TIM3RST;
    TIM3->CR1 = 0UL;
    TIM3->PSC = 0UL;
    TIM3->ARR = 0xFFFFUL;
    TIM3->CNT = 0UL;
    TIM3->SMCR = 0UL;
    TIM3->DIER = 0UL;
    TIM3->CCER = 0UL;
    TIM3->CCMR1 = TIM_CCMR1_CC1S_0 | TIM_CCMR1_CC2S_0;
    TIM3->TISEL = 0UL;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR = 0UL;
    TIM3->CCER = 0UL;
    TIM3->CR1 = TIM_CR1_CEN | TIM_CR1_URS;

    DMA1_Channel1->CCR = 0UL;
    DMA1_Channel2->CCR = 0UL;
    if (wait_register(&DMA1_Channel1->CCR, DMA_CCR_EN, 0UL) == 0U ||
        wait_register(&DMA1_Channel2->CCR, DMA_CCR_EN, 0UL) == 0U) { goto cleanup; }
    startup_wake = 0U;
    DMA1_Channel1->CNDTR = 1UL;
    DMA1_Channel1->CPAR = (uint32_t)&TIM3->CCR1;
    DMA1_Channel1->CMAR = (uint32_t)&startup_wake;
    DMA1_Channel1->CNBTR = 0UL;
    DMA1_Channel2->CNDTR = ATE430_HSI_CAPTURE_COUNT;
    DMA1_Channel2->CPAR = (uint32_t)&TIM3->CCR2;
    DMA1_Channel2->CMAR = (uint32_t)startup_reference;
    DMA1_Channel2->CNBTR = 0UL;
    MODIFY_REG(SYSCFG->CFGR[2], SYSCFG_CFGR3_DMA1_MAP1 | SYSCFG_CFGR3_DMA1_MAP2,
               36UL | (37UL << 8U)); /* RM12-2 / SDK: TIM3_CH1/CH2。 */
    DMA1->IFCR = 0xFFUL;
    DMA1_Channel1->CCR = DMA_CCR_PL_2 | DMA_CCR_PSIZE_0 | DMA_CCR_MSIZE_0 | DMA_CCR_EN;
    DMA1_Channel2->CCR = DMA_CCR_PL_0 | DMA_CCR_PL_1 | DMA_CCR_PSIZE_0 |
                         DMA_CCR_MSIZE_0 | DMA_CCR_MINC_0 | DMA_CCR_EN;
    TIM3->DIER = TIM_DIER_CC2DE;
    TIM3->CCER = TIM_CCER_CC2E;
    if (reference_precheck(range) == 0U) { goto cleanup; }
    /* 睡前预检完成后重新武装；醒后不再做此重置。 */
    TIM3->CCER = 0UL;
    TIM3->DIER = 0UL;
    DMA1_Channel2->CCR &= ~DMA_CCR_EN;
    if (wait_register(&DMA1_Channel2->CCR, DMA_CCR_EN, 0UL) == 0U) { goto cleanup; }
    DMA1_Channel2->CNDTR = ATE430_HSI_CAPTURE_COUNT;
    DMA1_Channel2->CMAR = (uint32_t)startup_reference;
    DMA1_Channel2->CCR |= DMA_CCR_EN;
    DMA1->IFCR = 0xF0UL;
    TIM3->SR = 0UL;
    TIM3->DIER = TIM_DIER_CC1DE | TIM_DIER_CC2DE;
    TIM3->CCER = TIM_CCER_CC1E | TIM_CCER_CC2E;
    DBGMCU->CR1 = 0UL;
    SCB->SCR = (SCB->SCR & ~(SCB_SCR_SEVONPEND_Msk | SCB_SCR_SLEEPONEXIT_Msk)) |
               SCB_SCR_SLEEPDEEP_Msk;
    __SEV();
    __WFE();
    /* DMA武装后等待参考一高一低，再入睡，减少入睡沿与参考上升沿的重合。
     * 这里不清DMA/捕获数据；所有睡前样本都保留给醒后按唤醒时间戳辨别。 */
    start = (uint16_t)TIM2->CNT;
    polls = 10000UL;
    while ((reference.gpio->IDR & (1UL << reference.pin)) == 0UL)
    {
        if (expired(start, &polls) != 0U) { ATE430_DiagFail(ATE_DIAG_ERROR_TIMEOUT); goto cleanup; }
    }
    while ((reference.gpio->IDR & (1UL << reference.pin)) != 0UL)
    {
        if (expired(start, &polls) != 0U) { ATE430_DiagFail(ATE_DIAG_ERROR_TIMEOUT); goto cleanup; }
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_ENTER_SLEEP);
    before_sleep = (uint8_t)(ATE430_HSI_CAPTURE_COUNT - DMA1_Channel2->CNDTR);
    if ((wake.gpio->IDR & wake_mask) != 0UL || DMA1_Channel1->CNDTR != 1UL ||
        before_sleep == 0U || before_sleep >= ATE430_HSI_CAPTURE_COUNT || dma_error() != 0U ||
        (TIM3->SR & (TIM_SR_CC1OF | TIM_SR_CC2OF)) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_ENTRY);
        goto cleanup;
    }
    EXTI->RTSR = wake_mask;
    witness_active_before = (uint16_t)TIM2->CNT;
    if (low_counter_read(&witness_low_before) == 0U) { goto cleanup; }
    EXTI->EMR = wake_mask;
    __DSB();
    __ISB();
    __WFE();
    /* 醒后禁止先初始化TIM3/清标志/换时钟，否则会丢掉要测的首周期。 */
    __DMB();
    EXTI->EMR = 0UL;
    if (low_counter_read(&witness_low_after) == 0U) { goto cleanup; }
    witness_active_after = (uint16_t)TIM2->CNT;
    if (ATE430_HsiStartupStopped((uint16_t)(witness_low_after - witness_low_before),
                                 (uint16_t)(witness_active_after - witness_active_before)) == 0U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_ENTRY);
        goto cleanup;
    }
    if ((wake.gpio->IDR & wake_mask) == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        goto cleanup;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_MONITOR);
    start = (uint16_t)TIM2->CNT;
    polls = 10000UL;
    for (;;)
    {
        uint8_t count;
        uint8_t window;
        if (dma_error() != 0U || (TIM3->SR & (TIM_SR_CC1OF | TIM_SR_CC2OF)) != 0UL ||
            (DMA1_Channel1->CNDTR == 0UL && (TIM3->SR & TIM_SR_CC1IF) != 0UL))
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_LOST_SAMPLE);
            break;
        }
        count = (uint8_t)(ATE430_HSI_CAPTURE_COUNT - DMA1_Channel2->CNDTR);
        if (count >= ATE430_HSI_CAPTURE_COUNT)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_COVERAGE);
            break;
        }
        __DMB();
        if (DMA1_Channel1->CNDTR == 0UL && (DMA1->ISR & DMA_ISR_TCIF1) != 0UL)
        {
            window = ATE430_HsiStartupWindow(startup_reference, count, before_sleep, startup_wake, range);
            if (window == ATE430_HSI_WINDOW_PASS) { result = 1U; break; }
            if (window == ATE430_HSI_WINDOW_RANGE) { ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH); break; }
            if (window == ATE430_HSI_WINDOW_COVERAGE) { ATE430_DiagFail(ATE_DIAG_ERROR_COVERAGE); break; }
        }
        if (expired(start, &polls) != 0U)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_TIMEOUT);
            break;
        }
    }

cleanup:
    stop_capture();
    LPTIM->CR = 0UL;
    LPTIM->IER = 0UL;
    EXTI->EMR = 0UL;
    SCB->SCR &= ~SCB_SCR_SLEEPDEEP_Msk;
    ATE430_DiagStage(ATE_DIAG_STAGE_RESTORE);
    PWR->CR1 &= ~(PWR_CR1_LPMS_ACTIVE | PWR_CR1_VR_MODE_SLP | PWR_CR1_LPMS_SLP);
    if (wait_register(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY) == 0U) { result = 0U; }
    __set_PRIMASK(irq_mask);
    return result;
}
