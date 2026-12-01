#include "ate_stage430.h"

/* 18首版参数：源、输入MHz、PLL倍数、输出脚、MCO分频码、HPRE、PPRE1、PPRE2。
 * 固定8字节一组；实际MCO输出/分频由硬件完成，ATE负责测频/限值。
 * 源01=HSI、02=LSI、03=HSE旁路、04=LSE旁路、05=HSI_PLL、06=HSE_PLL、
 * 07=HCLK、08=PCLK1、09=PCLK2。字段与旧09/0A/12不混用。 */
typedef struct
{
    uint8_t source;
    uint8_t input;
    uint8_t multiplier;
    uint8_t pin;
    uint8_t divider;
    uint8_t hpre;
    uint8_t ppre1;
    uint8_t ppre2;
} ClockRequest;

static uint8_t output_pin = 0xFFU;
static uint8_t pll_monitor_active;
static uint8_t pll_monitor_failed;
static uint8_t pll_monitor_source;

uint8_t ATE430_ClockMonitorActive(void)
{
    return pll_monitor_active;
}

uint8_t ATE430_ClockMonitorPoll(void)
{
    uint32_t pin;
    GPIO_TypeDef *gpio;
    if (pll_monitor_failed != 0U) { return 0U; }
    if (pll_monitor_active == 0U) { return 1U; }
    if ((RCC->CR & (RCC_CR_PLLON | RCC_CR_PLLRDY)) == (RCC_CR_PLLON | RCC_CR_PLLRDY))
    {
        return 1U;
    }
    /* CPU仍运行于HSI。只要本次轮询读到掉锁就锁存FAIL，不等重锁、不重试。
     * 撤MCO并把原输出脚保持L，使后续测频不能因PLL恢复而假通过。 */
    pll_monitor_failed = 1U;
    pll_monitor_active = 0U;
    ATE430_DiagMark(ATE_DIAG_TEST_CLOCK, pll_monitor_source, ATE_DIAG_STAGE_MONITOR);
    ATE430_DiagFail(ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    RCC->CFGR1 &= ~(RCC_CFGR1_MCO1SEL | RCC_CFGR1_MCO2SEL);
    if (output_pin != 0xFFU)
    {
        pin = output_pin & 15U;
        gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[output_pin >> 4U];
        gpio->BSRR = 1UL << (pin + 16U);
        gpio->OTYPER &= ~(1UL << pin);
        MODIFY_REG(gpio->PUPDR, 3UL << (pin * 2U), 0UL);
        MODIFY_REG(gpio->MODER, 3UL << (pin * 2U), 1UL << (pin * 2U));
    }
    __DSB();
    return 0U;
}

static uint8_t hsi_choice(uint8_t mhz)
{
    if (mhz == 8U) { return 1U; }
    if (mhz == 16U) { return 2U; }
    if (mhz == 24U) { return 3U; }
    if (mhz == 48U) { return 4U; }
    return 0U;
}

static uint8_t mco_instance(uint8_t pin)
{
    /* IOMUX v1.7.4的L列AF0；SDK HAL还残留420脚表，不能照抄。
     * 不从封装针号反推出端口；具体封装是否引出由ATE配置选定。 */
    switch (pin)
    {
        case 0x10U: case 0x29U: case 0x3DU: case 0x4BU: return 1U;
        case 0x08U: case 0x1DU: case 0x28U: case 0x31U: case 0x57U: return 2U;
        default: return 0U;
    }
}

static uint8_t validate(const ClockRequest *r)
{
    uint8_t pll = (r->source == 5U || r->source == 6U) ? 1U : 0U;
    if (r->source < 1U || r->source > 9U || r->divider > 8U || mco_instance(r->pin) == 0U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    if (ATE430_StagePinAllowed(r->pin >> 4U, r->pin & 15U) == 0U ||
        ((r->source == 4U) &&
         (r->pin == 0x3DU || (g_ate_diag.trigger.port_index == 3U && g_ate_diag.trigger.pin_index == 13U))) ||
        ((r->source == 3U || r->source == 6U) &&
         g_ate_diag.trigger.port_index == 5U && g_ate_diag.trigger.pin_index == 1U))
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_RESOURCE);
    }
    if ((r->source == 1U && hsi_choice(r->input) == 0U) ||
        ((r->source == 2U || r->source == 4U) && r->input != 0U) ||
        ((r->source == 3U || r->source == 6U) && (r->input < 4U || r->input > 32U)) ||
        (r->source == 5U && hsi_choice(r->input) == 0U && r->input != 4U) ||
        (r->source >= 7U && r->input != 48U) ||
        (pll == 0U && r->multiplier != 0U) ||
        (pll != 0U && (r->multiplier < 2U || r->multiplier > 16U ||
                      (uint32_t)r->input * r->multiplier > 192UL)))
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    if ((r->hpre != 0U && (r->hpre < 8U || r->hpre > 15U)) ||
        (r->ppre1 != 0U && (r->ppre1 < 4U || r->ppre1 > 7U)) ||
        (r->ppre2 != 0U && (r->ppre2 < 4U || r->ppre2 > 7U)) ||
        (r->source < 7U && (r->hpre != 0U || r->ppre1 != 0U || r->ppre2 != 0U)))
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    return 1U;
}

static uint8_t backup_access(void)
{
    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    (void)RCC->APBENR4;
    PWR->CR1 |= PWR_CR1_DBP;
    return ATE430_StageWait(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP,
                           1000UL, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static uint8_t prepare_hse(void)
{
    RCC->CR &= ~RCC_CR_HSEON;
    if (ATE430_StageWait(&RCC->CR, RCC_CR_HSERDY, 0UL,
                         10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    MODIFY_REG(GPIOF->MODER, 3UL << 2U, 3UL << 2U);
    MODIFY_REG(GPIOF->PUPDR, 3UL << 2U, 0UL);
    RCC->CR |= RCC_CR_HSEBYP | RCC_CR_HSEON;
    return ATE430_StageWait(&RCC->CR, RCC_CR_HSERDY, RCC_CR_HSERDY,
                           10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
}

static uint8_t prepare_source(const ClockRequest *r, uint8_t *mco_source)
{
    uint8_t choice = 1U;
    uint8_t pll = (r->source == 5U || r->source == 6U) ? 1U : 0U;
    if (r->source == 1U || r->source == 5U)
    {
        choice = r->input == 4U ? 1U : hsi_choice(r->input);
    }
    else if (r->source >= 7U)
    {
        choice = 4U;
    }
    if (ATE_PlatformSetClock(choice) != ATE_ERROR_NONE)
    {
        return 0U;
    }
    MODIFY_REG(RCC->CFGR2, RCC_CFGR2_PPRE2 | RCC_CFGR2_PPRE3, 0UL);
    ATE430_StageTimerStart();
    RCC->CR &= ~RCC_CR_PLLON;
    if (ATE430_StageWait(&RCC->CR, RCC_CR_PLLRDY, 0UL,
                         10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    if (backup_access() == 0U)
    {
        return 0U;
    }
    /* PD13同时是LSE输入和MCO1。前一档测过LSE时，必须先退出
     * 该振荡器的PAD占用，才能把PD13用于下一档MCO，不能只改AF。 */
    if (r->pin == 0x3DU)
    {
        RCC->BDCR &= ~RCC_BDCR_LSEON;
        if (ATE430_StageWait(&RCC->BDCR, RCC_BDCR_LSERDY, 0UL,
                             10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
    }
    MODIFY_REG(PWR->CR1, PWR_CR1_MR_VSEL,
               (pll != 0U && (uint32_t)r->input * r->multiplier > 144UL) ? PWR_CR1_MR_VSEL : 0UL);
    if (ATE430_StageWait(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY,
                         1000UL, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    if (r->source == 2U)
    {
        RCC->BDCR |= RCC_BDCR_LSION;
        *mco_source = 5U;
        return ATE430_StageWait(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY,
                               10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    }
    if (r->source == 4U)
    {
        RCC->BDCR &= ~RCC_BDCR_LSEON;
        if (ATE430_StageWait(&RCC->BDCR, RCC_BDCR_LSERDY, 0UL,
                             10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
        MODIFY_REG(GPIOD->MODER, 3UL << 26U, 3UL << 26U);
        MODIFY_REG(GPIOD->PUPDR, 3UL << 26U, 0UL);
        RCC->BDCR |= RCC_BDCR_LSEBYP | RCC_BDCR_LSEON;
        *mco_source = 6U;
        return ATE430_StageWait(&RCC->BDCR, RCC_BDCR_LSERDY, RCC_BDCR_LSERDY,
                               10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    }
    if ((r->source == 3U || r->source == 6U) && prepare_hse() == 0U)
    {
        return 0U;
    }
    if (pll != 0U)
    {
        /* 当前寄存器表RCC R36/R38/R40与SDK一致：PREDIV17:16、
         * MUL5:2、SRC0。RM旧PLL页的POSTDIV/5位MUL不适用于此表，保留
         * 其余位不写。输入4MHz用HSI8预分频/2，不靠变量模拟降频。 */
        MODIFY_REG(RCC->PLLCFGR1, RCC_PLLCFGR1_PLLSRC | RCC_PLLCFGR1_PLLMUL |
                   RCC_PLLCFGR1_PLL_PREDIV,
                   ((uint32_t)(r->multiplier - 2U) << RCC_PLLCFGR1_PLLMUL_Pos) |
                   (r->source == 6U ? RCC_PLLCFGR1_PLLSRC : 0UL) |
                   ((r->source == 5U && r->input == 4U) ? RCC_PLLCFGR1_PLL_PREDIV_0 : 0UL));
        RCC->CR |= RCC_CR_PLLON;
        *mco_source = 4U;
        return ATE430_StageWait(&RCC->CR, RCC_CR_PLLRDY, RCC_CR_PLLRDY,
                               10000UL, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    }
    if (r->source >= 7U)
    {
        *mco_source = (uint8_t)(r->source + 3U); /* HCLK=10/PCLK1=11/PCLK2=12 */
    }
    else
    {
        *mco_source = r->source == 3U ? 3U : 2U;
    }
    return 1U;
}

static void release_output(void)
{
    if (output_pin != 0xFFU)
    {
        GPIO_TypeDef *gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[output_pin >> 4U];
        MODIFY_REG(gpio->MODER, 3UL << ((output_pin & 15U) * 2U),
                   3UL << ((output_pin & 15U) * 2U));
        output_pin = 0xFFU;
    }
    RCC->CFGR1 &= ~(RCC_CFGR1_MCO1SEL | RCC_CFGR1_MCO2SEL);
}

static void configure_output(const ClockRequest *r, uint8_t mco_source)
{
    uint32_t pin = r->pin & 15U;
    uint32_t pre = r->divider == 0U ? 0UL : (uint32_t)r->divider + 7UL;
    uint32_t shift = mco_instance(r->pin) == 1U ? 16UL : 24UL;
    GPIO_TypeDef *gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[r->pin >> 4U];
    MODIFY_REG(gpio->AFR[pin / 8U], 15UL << ((pin % 8U) * 4U), 0UL);
    gpio->OTYPER &= ~(1UL << pin);
    MODIFY_REG(gpio->OSPEEDR, 3UL << (pin * 2U), 3UL << (pin * 2U));
    MODIFY_REG(gpio->PUPDR, 3UL << (pin * 2U), 0UL);
    MODIFY_REG(RCC->CFGR1, 0xFFUL << shift,
               ((uint32_t)mco_source | (pre << 4U)) << shift);
    MODIFY_REG(gpio->MODER, 3UL << (pin * 2U), 2UL << (pin * 2U));
    output_pin = r->pin;
}

static uint8_t restore_after_bus_measurement(void)
{
    GPIO_TypeDef *gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[g_ate_diag.trigger.port_index];
    uint32_t mask = 1UL << g_ate_diag.trigger.pin_index;
    uint16_t start;
    uint8_t long_high = 0U;
    /* 用户确认复用原触发脚H5ms/L握手。测量等待不设软件超时，
     * 直到机台主动结束本点才改变分频，不能提前恢复后让ATE测错点。 */
    while ((gpio->IDR & mask) == 0UL) { }
    /* 先撤下MCO，再恢复CPU与总线。此RMW无需低频时钟下调用大段初始化。
     * SYSCLK本来就是HSI48，不开启PLL，也不借复位恢复接收。 */
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1 |
               RCC_CFGR1_MCO1SEL | RCC_CFGR1_MCO2SEL, 0UL);
    MODIFY_REG(RCC->CFGR2, RCC_CFGR2_PPRE2 | RCC_CFGR2_PPRE3, 0UL);
    __DSB();
    __ISB();
    SystemCoreClockUpdate();
    ATE430_RefreshReceiveTimer();
    NVIC_EnableIRQ(TIM2_IRQn);
    release_output();
    ATE430_StageTimerStart();
    ATE430_DiagStage(ATE_DIAG_STAGE_RESTORE);
    start = (uint16_t)TIM3->CNT;
    while ((gpio->IDR & mask) != 0UL)
    {
        if ((uint16_t)((uint16_t)TIM3->CNT - start) >= 1000U)
        {
            long_high = 1U;
        }
    }
    /* 防止把普通84us数据帧的起始高位错当成恢复握手，吞掉下一帧。
     * 5ms是机台保证值，1ms仅为固件拒绝短数据脉冲的资格检查。 */
    if (long_high == 0U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_PARAMETERS);
    return 1U;
}

static void receive_request(uint8_t format, ClockRequest *r)
{
    uint8_t selector;
    /* 两个旧帧只适配参数，不另建测频/变频实现。
     * 当前产品统一PA8、/128，不能照搬420的PA4输出路由。 */
    r->source = 1U;
    r->input = 0U;
    r->multiplier = 0U;
    r->pin = 0x08U;
    r->divider = 7U;
    r->hpre = 0U;
    r->ppre1 = 0U;
    r->ppre2 = 0U;
    if (format == 0x09U)
    {
        selector = ATE_ReceiveByte();
        switch (selector)
        {
            case 1U: r->input = 8U; break;
            case 2U: r->input = 16U; break;
            case 3U: r->input = 24U; break;
            case 4U: r->input = 48U; break;
            default: break; /* input=0由公共校验报错，不钳位或换成默认频率。 */
        }
    }
    else if (format == 0x12U)
    {
        r->hpre = ATE_ReceiveByte();
        r->ppre1 = ATE_ReceiveByte();
        r->ppre2 = ATE_ReceiveByte();
        selector = ATE_ReceiveByte();
        r->source = (selector >= 1U && selector <= 3U) ? (uint8_t)(selector + 6U) : 0U;
        r->input = 48U;
        /* 旧帧允许HPRE 0xxx、PPRE 0xx这些/1别名。只归一化合法别名，
         * 高于位宽的非法值保留给公共校验拒绝，不截断高位。 */
        if (r->hpre <= 7U) { r->hpre = 0U; }
        if (r->ppre1 <= 3U) { r->ppre1 = 0U; }
        if (r->ppre2 <= 3U) { r->ppre2 = 0U; }
    }
    else
    {
        r->source = ATE_ReceiveByte();
        r->input = ATE_ReceiveByte();
        r->multiplier = ATE_ReceiveByte();
        r->pin = ATE_ReceiveByte();
        r->divider = ATE_ReceiveByte();
        r->hpre = ATE_ReceiveByte();
        r->ppre1 = ATE_ReceiveByte();
        r->ppre2 = ATE_ReceiveByte();
    }
}

static uint8_t clock_loop(uint8_t format)
{
    ClockRequest r;
    uint8_t mco_source;
    for (;;)
    {
        /* 不增加项目间全局热切换；仅本Clock Check内部连续配置。 */
        receive_request(format, &r);
        /* 完整下一档参数收完前，仍检查当前PLL输出。失败不能被下一档覆盖。
         * 从此处正常退出监测，之后主动关闭PLL属于换档，不算掉锁。 */
        if (ATE430_ClockMonitorPoll() == 0U) { return 0U; }
        pll_monitor_active = 0U;
        ATE430_DiagMark(ATE_DIAG_TEST_CLOCK, r.source, ATE_DIAG_STAGE_CONFIG);
        if (validate(&r) == 0U)
        {
            release_output();
            return 0U;
        }
        release_output();
        if (prepare_source(&r, &mco_source) == 0U)
        {
            return 0U;
        }
        configure_output(&r, mco_source);
        if (r.source == 5U || r.source == 6U)
        {
            pll_monitor_source = r.source;
            pll_monitor_active = 1U;
            if (ATE430_ClockMonitorPoll() == 0U) { return 0U; }
        }
        if (r.source >= 7U)
        {
            /* 测量真实总线分频，低频时暂停收帧；测后按已确认H5ms/L恢复。 */
            TIM2->CR1 &= ~TIM_CR1_CEN;
            NVIC_DisableIRQ(TIM2_IRQn);
            MODIFY_REG(RCC->CFGR2, RCC_CFGR2_PPRE2, (uint32_t)r.ppre2 << RCC_CFGR2_PPRE2_Pos);
            MODIFY_REG(RCC->CFGR1, RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1,
                       ((uint32_t)r.hpre << RCC_CFGR1_HPRE_Pos) |
                       ((uint32_t)r.ppre1 << RCC_CFGR1_PPRE1_Pos));
            __DSB();
            __ISB();
            SystemCoreClockUpdate();
            ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
            if (restore_after_bus_measurement() == 0U)
            {
                return 0U;
            }
        }
        else
        {
            ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
        }
    }
}

uint8_t ATE430_ClockCheck(void)
{
    return clock_loop(0x18U);
}

uint8_t ATE430_ClockLegacy(uint8_t command)
{
    if (command != 0x09U && command != 0x12U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_ENTRY);
    }
    return clock_loop(command);
}
