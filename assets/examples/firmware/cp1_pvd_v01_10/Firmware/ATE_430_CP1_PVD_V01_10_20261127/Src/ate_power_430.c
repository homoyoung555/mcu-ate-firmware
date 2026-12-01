#include "ate_board_430.h"
#include "ate_cp1_430.h"
#include "ate_iwdg_430.h"

#define POWER_IWDG_KR (*(volatile uint32_t *)0x40003000UL)
#define POWER_IWDG_PR (*(volatile uint32_t *)0x40003004UL)
#define POWER_IWDG_RLR (*(volatile uint32_t *)0x40003008UL)
#define POWER_IWDG_SR (*(volatile uint32_t *)0x4000300CUL)

#define POWER_MARKER 0x50575243UL
#define POWER_CHECK 0xA7592C81UL
#define RTC_EVENTS (RTC_CRL_SECF | RTC_CRL_ALRF | RTC_CRL_OWF)
#define RESET_BAD (RCC_CSR_SFTRSTF | RCC_CSR_WWDGRSTF | RCC_CSR_LPWRRSTF | \
                   RCC_CSR_OBLRSTF | RCC_CSR_PLLULRSTF)

/* 430 RM实际PDF204页：LPTIM为直接输入线26，24/25为I2C1/2。
 * 不使用旧SDK的EXTI24宏；直接输入线不写RTSR/FTSR/PR中的保留位。 */
#define POWER_WAKE_LPTIM 0x0AU
#define POWER_LPTIM_EXTI (1UL << 26U)
static volatile uint8_t lptim_wake_armed;
static volatile uint8_t lptim_wake_seen;

/* PCD102寄存器列表RCC R133..201：只改有定义位，保留位保持原值。
 * APBENR3 bit2在旧SDK写UART3EN，但本产品表定义为reserved，因此不写该位。
 * FLASHSMEN/SRAMSMEN仅影响Sleep；清零不会关闭Run中的Flash/SRAM访问。 */
#define POWER_AHB1_MASK (RCC_AHBENR1_DMA1EN | RCC_AHBENR1_DMA2EN | \
                         RCC_AHBENR1_FLASHSMEN | RCC_AHBENR1_SRAMSMEN | \
                         RCC_AHBENR1_QSPIEN | RCC_AHBENR1_PSRAMEN | RCC_AHBENR1_CRCEN)
#define POWER_AHB2_MASK (RCC_AHBENR2_GPIOAEN | RCC_AHBENR2_GPIOBEN | RCC_AHBENR2_GPIOCEN | \
                         RCC_AHBENR2_GPIODEN | RCC_AHBENR2_GPIOEEN | RCC_AHBENR2_GPIOFEN)
#define POWER_AHB3_MASK (RCC_AHBENR3_DISPEN | RCC_AHBENR3_G2DEN)
#define POWER_APB1_MASK (RCC_APBENR1_TIM1EN | RCC_APBENR1_TIM2EN | RCC_APBENR1_TIM3EN | \
                         RCC_APBENR1_TIM4EN | RCC_APBENR1_TIM5EN | RCC_APBENR1_TIM6EN | \
                         RCC_APBENR1_TIM7EN | RCC_APBENR1_TIM8EN | RCC_APBENR1_TIM20EN)
#define POWER_APB2_MASK (RCC_APBENR2_EPWMEN | RCC_APBENR2_LPTIMEN | RCC_APBENR2_WWDGEN)
#define POWER_APB3_MASK (RCC_APBENR3_UART1EN | RCC_APBENR3_UART2EN | RCC_APBENR3_USARTEN | \
                         RCC_APBENR3_LPUARTEN | RCC_APBENR3_I2C1EN | RCC_APBENR3_I2C2EN | \
                         RCC_APBENR3_SPI1EN | RCC_APBENR3_SPI2EN | RCC_APBENR3_FDCANEN)
#define POWER_APB4_MASK (RCC_APBENR4_SYSCFGEN | RCC_APBENR4_VREFBUFEN | RCC_APBENR4_PWREN | \
                         RCC_APBENR4_ADC1EN | RCC_APBENR4_ADC2EN | RCC_APBENR4_ADC3EN | \
                         RCC_APBENR4_DAC12EN | RCC_APBENR4_DAC34EN | RCC_APBENR4_OPAEN | RCC_APBENR4_COMPEN)

typedef struct
{
    volatile uint32_t *reg;
    uint32_t mask;
} PowerClockGate;

static uint8_t apply_peripheral_clocks(uint8_t enable)
{
    static const PowerClockGate gates[7] =
    {
        {&RCC->AHBENR1, POWER_AHB1_MASK},
        {&RCC->AHBENR2, POWER_AHB2_MASK},
        {&RCC->AHBENR3, POWER_AHB3_MASK},
        {&RCC->APBENR1, POWER_APB1_MASK},
        {&RCC->APBENR2, POWER_APB2_MASK},
        {&RCC->APBENR3, POWER_APB3_MASK},
        {&RCC->APBENR4, POWER_APB4_MASK}
    };
    uint32_t i;
    uint32_t expected;
    /* WWDGEN是RS，置1后写0无效，只能复位清除。不能把关不掉的时钟报成全关。 */
    if (enable == 0U && (RCC->APBENR2 & RCC_APBENR2_WWDGEN) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }
    for (i = 0UL; i < 7UL; i++)
    {
        expected = enable != 0U ? gates[i].mask : 0UL;
        if (gates[i].reg == &RCC->APBENR4)
        {
            expected |= RCC_APBENR4_PWREN; /* 电源模式切换必需，OFF也保持。 */
        }
        MODIFY_REG(*gates[i].reg, gates[i].mask, expected);
    }
    __DSB();
    __ISB();
    for (i = 0UL; i < 7UL; i++)
    {
        expected = enable != 0U ? gates[i].mask : 0UL;
        if (gates[i].reg == &RCC->APBENR4) { expected |= RCC_APBENR4_PWREN; }
        if ((*gates[i].reg & gates[i].mask) != expected)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
            return 0U;
        }
    }
    return 1U;
}

static uint8_t wait_bits(volatile const uint32_t *reg, uint32_t mask, uint32_t value)
{
    uint32_t remaining = ATE430_CLOCK_POLL_LIMIT;
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    while ((*reg & mask) != value)
    {
        /* 复位恢复期间可能仍是极短IWDG周期。等待PR/RLR同步时也必须喂狗。
         * 未启动的IWDG收到AAAA不会启动；不写CCCC。 */
        POWER_IWDG_KR = 0xAAAAUL;
        if (remaining-- == 0UL)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
            return 0U;
        }
    }
    return 1U;
}

static uint32_t receive_number(uint8_t bytes)
{
    uint32_t value = 0UL;
    while (bytes-- != 0U)
    {
        value = (value << 8U) | ATE_ReceiveByte();
    }
    return value;
}

static uint32_t rtc_counter(void)
{
    uint32_t high;
    uint32_t low;
    do
    {
        high = RTC->CNTH & 0xFFFFUL;
        low = RTC->CNTL & 0xFFFFUL;
    } while (high != (RTC->CNTH & 0xFFFFUL));
    return (high << 16U) | low;
}

static uint8_t backup_access(void)
{
    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    PWR->CR1 |= PWR_CR1_DBP;
    return wait_bits(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP);
}

static uint8_t watchdog(uint32_t divider, uint32_t reload)
{
    uint32_t code = 0UL;
    while (divider > 4UL)
    {
        divider >>= 1U;
        code++;
    }
    POWER_IWDG_KR = 0xAAAAUL;
    if (wait_bits(&POWER_IWDG_SR, IWDG_SR_PVU | IWDG_SR_RVU, 0UL) == 0U)
    {
        return 0U;
    }
    POWER_IWDG_KR = 0x5555UL;
    POWER_IWDG_PR = code;
    if (wait_bits(&POWER_IWDG_SR, IWDG_SR_PVU | IWDG_SR_RVU, 0UL) == 0U)
    {
        return 0U;
    }
    POWER_IWDG_KR = 0x5555UL;
    POWER_IWDG_RLR = reload;
    if (wait_bits(&POWER_IWDG_SR, IWDG_SR_PVU | IWDG_SR_RVU, 0UL) == 0U)
    {
        return 0U;
    }
    if ((POWER_IWDG_PR & 7UL) != code || (POWER_IWDG_RLR & 0xFFFUL) != reload)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    POWER_IWDG_KR = 0xAAAAUL;
    return 1U;
}

static uint8_t rtc_prepare(uint8_t source, uint32_t divider, uint32_t alarm)
{
    uint32_t selection;
    /* 先复位备份域再写本项标记，绝不在写阶段标记后BDRST。 */
    RCC->BDCR |= RCC_BDCR_BDRST;
    __DSB();
    RCC->BDCR &= ~RCC_BDCR_BDRST;
    if (source == 1U)
    {
        RCC->BDCR |= RCC_BDCR_LSION;
        selection = RCC_BDCR_RTCSEL_1;
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY) == 0U)
        {
            return 0U;
        }
    }
    else
    {
        GPIOD->MODER |= 3UL << 26U; /* LSE外部ATE时钟，PD13。 */
        GPIOD->PUPDR &= ~(3UL << 26U);
        RCC->BDCR |= RCC_BDCR_LSEBYP | RCC_BDCR_LSEON;
        selection = RCC_BDCR_RTCSEL_0;
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSERDY, RCC_BDCR_LSERDY) == 0U)
        {
            return 0U;
        }
    }
    MODIFY_REG(RCC->BDCR, RCC_BDCR_RTCSEL, selection | RCC_BDCR_RTCEN);
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF) == 0U)
    {
        return 0U;
    }
    (void)RTC->CRL;
    RTC->CRL = RTC_EVENTS; /* RSF=0，RC_W0事件写1保留。 */
    if (wait_bits(&RTC->CRL, RTC_CRL_RSF | RTC_CRL_RTOFF,
                   RTC_CRL_RSF | RTC_CRL_RTOFF) == 0U)
    {
        return 0U;
    }
    RTC->CRH = 0UL;
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF) == 0U)
    {
        return 0U;
    }
    RTC->CRL = RTC_CRL_CNF | RTC_CRL_RSF; /* 清三种旧事件。 */
    RTC->PRLH = (divider - 1UL) >> 16U;
    RTC->PRLL = (divider - 1UL) & 0xFFFFUL;
    RTC->CNTH = 0UL;
    RTC->CNTL = 0UL;
    RTC->ALRH = alarm >> 16U;
    RTC->ALRL = alarm & 0xFFFFUL;
    RTC->CRL = RTC_CRL_RSF;
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF) == 0U)
    {
        return 0U;
    }
    RTC->CRH = RTC_CRH_ALRIE;
    return wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF);
}

static void quiet_peripherals(uint8_t gpio, uint8_t rtc_source)
{
    uint32_t port;
    SysTick->CTRL = 0UL;
    TIM2->CR1 = 0UL;
    TIM3->CR1 = 0UL;
    NVIC_DisableIRQ(TIM2_IRQn);
    NVIC_DisableIRQ(RTC_IRQn);
    NVIC_DisableIRQ(RTC_Alarm_IRQn);
    NVIC_ClearPendingIRQ(RTC_IRQn);
    NVIC_ClearPendingIRQ(RTC_Alarm_IRQn);
    /* 仅关闭本集合确实打开的TIM。SWD/结果脚保持原输入或AF，其他IO模拟态。
     * 不沿用旧产品整端口关时钟/重配烧录脚的写法。 */
    RCC->APBENR1 &= ~(RCC_APBENR1_TIM2EN | RCC_APBENR1_TIM3EN);
    for (port = 0UL; port < 6UL; port++)
    {
        GPIO_TypeDef *pins = (GPIO_TypeDef *)(GPIOA_BASE + port * 0x400UL);
        uint32_t pin;
        for (pin = 0UL; pin < 16UL; pin++)
        {
            if (ATE430_ResultPinReserved((uint8_t)port, (uint8_t)pin) != 0U ||
                (gpio != 0xFFU && port == (gpio >> 4U) && pin == (gpio & 15U)) ||
                (rtc_source == 2U && port == 3UL && pin == 13UL) ||
                (port == 4UL && (pin == 3UL || pin == 5UL || pin == 7UL)) ||
                (port == 5UL && pin == 0UL))
            {
                continue;
            }
            pins->MODER |= 3UL << (pin * 2UL);
            pins->PUPDR &= ~(3UL << (pin * 2UL));
        }
    }
    DBGMCU->CR1 = 0UL;
}

uint8_t ATE430_Cp1PowerEarlyBoot(void)
{
    uint32_t cause = RCC->CSR;
    uint32_t status;
    uint32_t identity;
    uint32_t alarm;
    uint8_t mode;
    uint8_t source;
    uint8_t valid;

    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    if (RTC->BKPDR0 != POWER_MARKER)
    {
        return ATE430_IWDG_NORMAL;
    }
    if ((cause & RCC_CSR_IWDGRSTF) != 0UL)
    {
        POWER_IWDG_KR = 0xAAAAUL; /* 本项标记确认后立即重装，先于诊断函数调用。 */
    }
    identity = RTC->BKPDR1;
    alarm = RTC->BKPDR2;
    mode = (uint8_t)(identity >> 4U);
    source = (uint8_t)(identity & 15UL);
    status = PWR->SR;
    /* RRS=0不能相信原诊断字。此链只依赖外设/栈/Flash和4字节诊断。 */
    ATE430_DiagBoot();
    ATE430_DiagMark(ATE_DIAG_TEST_PWR, (uint8_t)identity, ATE_DIAG_STAGE_RESTORE);
    if ((cause & RCC_CSR_IWDGRSTF) != 0UL)
    {
        POWER_IWDG_KR = 0xAAAAUL;
        if (watchdog(256UL, 0xFFFUL) == 0U)
        {
            return ATE430_IWDG_FAILURE;
        }
    }
    valid = (identity == ((uint32_t)mode << 4U | source) &&
             mode >= 1U && mode <= 3U && source >= 2U && source <= 4U &&
             RTC->BKPDR3 == (identity ^ alarm ^ POWER_CHECK) &&
             (cause & RESET_BAD) == 0UL) ? 1U : 0U;
    if (mode == 3U)
    {
        valid &= (status & PWR_SR_SBF) != 0UL ? 1U : 0U;
    }
    else
    {
        valid &= (status & PWR_SR_SBF) == 0UL ? 1U : 0U;
    }
    if (source == 2U)
    {
        /* CRH/CRL会受系统复位影响，不把丢失的ALRF作为必然保持位。
         * 本次唯一RTC唤醒+SBF+保持的ALR/CNT组合，排除看门狗等复位。 */
        valid &= (mode == 3U && alarm != 0UL &&
                  (cause & RCC_CSR_IWDGRSTF) == 0UL) ? 1U : 0U;
        if (wait_bits(&RTC->CRL, RTC_CRL_RSF, RTC_CRL_RSF) == 0U)
        {
            return ATE430_IWDG_FAILURE;
        }
        valid &= (rtc_counter() >= alarm &&
                  (((RTC->ALRH & 0xFFFFUL) << 16U) | (RTC->ALRL & 0xFFFFUL)) == alarm) ? 1U : 0U;
    }
    else if (source == 3U)
    {
        valid &= (cause & RCC_CSR_IWDGRSTF) != 0UL ? 1U : 0U;
    }
    else
    {
        valid &= ((cause & RCC_CSR_PINRSTF) != 0UL &&
                  (cause & (RCC_CSR_PWRRSTF | RCC_CSR_IWDGRSTF)) == 0UL) ? 1U : 0U;
    }
    if (backup_access() == 0U)
    {
        return ATE430_IWDG_FAILURE;
    }
    RTC->BKPDR0 = 0UL;
    __DSB();
    if (RTC->BKPDR0 != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return ATE430_IWDG_FAILURE;
    }
    PWR->SCR = PWR_SCR_CSBF | PWR_SCR_CWUF;
    RCC->CSR |= RCC_CSR_RMVF;
    if (valid == 0U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return ATE430_IWDG_FAILURE;
    }
    return ATE430_IWDG_SOFTWARE_PASS; /* 共用最终HH/持续喂狗保持，不共用Run15判据。 */
}

static void lptim_wake_stop(void)
{
    NVIC_DisableIRQ(LPTIM_IRQn);
    lptim_wake_armed = 0U;
    LPTIM->CR = 0UL;
    LPTIM->IER = 0UL; /* IER仅在ENABLE=0时修改。 */
    LPTIM->ICR = 0x7FUL;
    EXTI->IMR &= ~POWER_LPTIM_EXTI;
    NVIC_ClearPendingIRQ(LPTIM_IRQn);
}

static uint8_t lptim_enable_settle(uint8_t divider)
{
    uint32_t polls = ATE430_CLOCK_POLL_LIMIT;
    uint32_t delay_us = 100UL * (uint32_t)divider;
    /* RM26.3.10要求ENABLE后等两计数时钟。独立TIM3只用于准备期，
     * 8MHz/8=1MHz；按LSI窗口下限留裕量，不靠编译器NOP循环估时。
     * 最终SNGSTRT在进入Stop之前才写，此等待不消耗被测计数周期。 */
    RCC->APBENR1 |= RCC_APBENR1_TIM3EN;
    (void)RCC->APBENR1;
    TIM3->CR1 = 0UL;
    TIM3->PSC = 7UL;
    TIM3->ARR = 0xFFFFUL;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR = 0UL;
    TIM3->CNT = 0UL;
    TIM3->CR1 = TIM_CR1_CEN;
    while (TIM3->CNT < delay_us)
    {
        if (polls-- == 0UL)
        {
            TIM3->CR1 = 0UL;
            RCC->APBENR1 &= ~RCC_APBENR1_TIM3EN;
            ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
            return 0U;
        }
    }
    TIM3->CR1 = 0UL;
    RCC->APBENR1 &= ~RCC_APBENR1_TIM3EN;
    return 1U;
}

static uint8_t lptim_wake_prepare(uint8_t divider, uint16_t arr)
{
    uint32_t prescaler = 0UL;
    uint32_t d = divider;
    while (d > 1UL) { d >>= 1U; prescaler++; }
    lptim_wake_armed = 0U;
    lptim_wake_seen = 0U;
    RCC->BDCR |= RCC_BDCR_LSION;
    if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY) == 0U) { return 0U; }
    RCC->APBENR2 |= RCC_APBENR2_LPTIMEN;
    (void)RCC->APBENR2;
    RCC->APBRSTR2 |= RCC_APBRSTR2_LPTIMRST;
    RCC->APBRSTR2 &= ~RCC_APBRSTR2_LPTIMRST;
    MODIFY_REG(RCC->CCIPR2, RCC_CCIPR2_LPTIMSEL, RCC_CCIPR2_LPTIMSEL_0);
    lptim_wake_stop();
    LPTIM->CFGR = prescaler << LPTIM_CFGR_PRESC_Pos;
    LPTIM->OR = 0UL; /* 内部定时，不配置任何外部LPTIM输入/输出。 */
    LPTIM->IER = LPTIM_IER_ARRMIE;
    LPTIM->CR = LPTIM_CR_ENABLE;
    if (lptim_enable_settle(divider) == 0U) { lptim_wake_stop(); return 0U; }
    LPTIM->ARR = arr;
    if (wait_bits(&LPTIM->ISR, LPTIM_ISR_ARROK, LPTIM_ISR_ARROK) == 0U)
    {
        lptim_wake_stop();
        return 0U;
    }
    if (LPTIM->ARR != arr || LPTIM->IER != LPTIM_IER_ARRMIE ||
        LPTIM->CFGR != (prescaler << LPTIM_CFGR_PRESC_Pos) ||
        (RCC->CCIPR2 & RCC_CCIPR2_LPTIMSEL) != RCC_CCIPR2_LPTIMSEL_0)
    {
        lptim_wake_stop();
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    LPTIM->ICR = 0x7FUL;
    if (wait_bits(&LPTIM->ISR, 0x7FUL, 0UL) == 0U)
    {
        lptim_wake_stop();
        return 0U;
    }
    NVIC_ClearPendingIRQ(LPTIM_IRQn);
    NVIC_SetPriority(LPTIM_IRQn, 0U);
    return 1U;
}

void LPTIM_IRQHandler(void)
{
    uint32_t flags = LPTIM->ISR & LPTIM->IER;
    /* 只有本次武装的ARRM能留下有效证据。ARROK/CMPM/任意其他IRQ不算。 */
    lptim_wake_seen = (lptim_wake_armed != 0U && flags == LPTIM_ISR_ARRM) ? 1U : 2U;
    lptim_wake_stop();
}

static uint8_t lptim_wake_sleep(void)
{
    /* 调用时PRIMASK=1。保持到WFI返回，避免IRQ先执行完而WFI随后永久睡眠。 */
    lptim_wake_armed = 1U;
    lptim_wake_seen = 0U;
    EXTI->IMR = POWER_LPTIM_EXTI;
    NVIC_ClearPendingIRQ(LPTIM_IRQn);
    NVIC_EnableIRQ(LPTIM_IRQn);
    LPTIM->CR |= LPTIM_CR_SNGSTRT;
    __DSB();
    __ISB();
    if (NVIC_GetEnableIRQ(LPTIM_IRQn) == 0UL ||
        (LPTIM->ISR & LPTIM_ISR_ARRM) != 0UL || NVIC_GetPendingIRQ(LPTIM_IRQn) != 0UL)
    {
        lptim_wake_stop();
        __enable_irq();
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return 0U;
    }
    __WFI();
    /* WFI可被已使能的中断请求唤醒，PRIMASK仍屏蔽异常执行。
     * 现在开放IRQ，由真实LPTIM向量锁存ARRM；其他原因退出将因seen!=1失败。 */
    __enable_irq();
    __ISB();
    if (lptim_wake_seen != 1U)
    {
        lptim_wake_stop();
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return 0U;
    }
    lptim_wake_stop();
    RCC->APBENR2 &= ~RCC_APBENR2_LPTIMEN;
    return 1U;
}

static void gpio_wake_time_prepare(void)
{
    /* 沿420 POWER模式06的双脚计时方法，适配CP1仅PD10/PC1。
     * 收参结束后PD10改为计时输出；先预装L，再切输出，避免旧ODR造成假上升沿。 */
    RCC->AHBENR2 |= RCC_AHBENR2_GPIODEN | RCC_AHBENR2_GPIOCEN;
    (void)RCC->AHBENR2;
    GPIOD->BSRR = 1UL << 26U;
    GPIOD->OTYPER &= ~(1UL << 10U);
    MODIFY_REG(GPIOD->OSPEEDR, 3UL << 20U, 3UL << 20U);
    GPIOD->PUPDR &= ~(3UL << 20U);
    MODIFY_REG(GPIOD->MODER, 3UL << 20U, 1UL << 20U);
    __DSB();
}

__attribute__((naked, noinline)) static void gpio_wake_time_edge(volatile uint32_t *bsrr __attribute__((unused)),
                                                              uint32_t mask __attribute__((unused)))
{
    /* r0/r1在睡前已装好。醒后第一条指令必须就是STR，不先跑C分支、
     * 诊断、MR恢复、HSI切换或函数序言。最终AXF还要逐条验证。 */
    __asm volatile
    (
        "dsb sy\n"
        "wfe\n"
        "str r1, [r0]\n"
        "bx lr\n"
    );
}

__attribute__((noreturn, noinline)) static void gpio_wake_time_hold(void)
{
    /* 专用计时项保持PD10=H，PC1仍为输入；不走普通HH发布的PD10回低等待。 */
    for (;;) { __NOP(); }
}

uint8_t ATE430_Cp1PowerRun(void)
{
    uint8_t regulator = ATE_ReceiveByte();
    uint8_t voltage = ATE_ReceiveByte();
    uint8_t selector = ATE_ReceiveByte();
    uint8_t peripherals = 0U;
    uint8_t mode = 0U;
    uint8_t source = 0U;
    uint8_t gpio = 0xFFU;
    uint8_t rtc_source = 0U;
    uint8_t lptim_instance = 0U;
    uint8_t lptim_type = 0U;
    uint8_t lptim_clock = 0U;
    uint8_t lptim_divider = 0U;
    uint8_t lptim_event = 0U;
    uint32_t divider = 0UL;
    uint32_t value = 0UL;
    uint32_t identity;
    uint32_t event = 0UL;
    uint32_t timing_edge = 0UL;
    GPIO_TypeDef *wake_gpio = GPIOA;

    if (selector >= 1U && selector <= 5U)
    {
        /* V01_05：纯功耗第六字节必发，00关外设时钟、01全开。
         * 80功能唤醒沿原帧，不新增参数或改变外部刺激时序。 */
        peripherals = ATE_ReceiveByte();
    }
    if (selector == 0x80U)
    {
        mode = ATE_ReceiveByte();
        source = ATE_ReceiveByte();
        if (source == 1U)
        {
            gpio = ATE_ReceiveByte();
        }
        else if (source == 2U)
        {
            rtc_source = ATE_ReceiveByte();
            divider = receive_number(4U);
            value = receive_number(4U);
        }
        else if (source == 3U)
        {
            divider = receive_number(2U);
            value = receive_number(2U);
        }
        else if (source == POWER_WAKE_LPTIM)
        {
            /* 实例/配置类型/内核源/实际分频/目标事件/ARR16，高字节先发。
             * 当前仅01实例、01内部定时、01 LSI、01 ARRM；其他组合拒绝。 */
            lptim_instance = ATE_ReceiveByte();
            lptim_type = ATE_ReceiveByte();
            lptim_clock = ATE_ReceiveByte();
            lptim_divider = ATE_ReceiveByte();
            lptim_event = ATE_ReceiveByte();
            value = receive_number(2U);
        }
    }
    if (selector == 6U)
    {
        /* 420原POWER模式06在430的固定CP1计时适配。
         * 五字节01 0D 02 01 06；没有外设开关或GPIO参数尾字节。 */
        mode = 2U;
        source = 1U;
        gpio = 0x21U;
    }
    ATE430_DiagMark(ATE_DIAG_TEST_PWR, selector == 6U ? 6U : (uint8_t)((mode << 4U) | source),
                    ATE_DIAG_STAGE_PARAMETERS);
    if (regulator < 1U || regulator > 2U || voltage < 1U || voltage > 2U || peripherals > 1U)
    {
        goto parameter_error;
    }
    if (selector != 0x80U && (selector < 1U || selector > 6U))
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_ENTRY);
        return 0U;
    }
    if (selector == 6U && (regulator != 2U || voltage != 1U))
    {
        goto parameter_error;
    }
    if (selector == 0x80U || selector == 6U)
    {
        if (mode < 1U || mode > 3U || source < 1U || source > 10U)
        {
            goto parameter_error;
        }
        if (source > 4U && source != POWER_WAKE_LPTIM)
        {
            /* 完整通用能力保留在开发清单；CP1版未实现分支明确报错，不冒充PASS。 */
            ATE430_DiagFail(ATE_DIAG_ERROR_ENTRY);
            return 0U;
        }
        if ((mode == 1U && regulator != 1U) || (mode == 2U && regulator != 2U) ||
            (source == 1U && mode == 3U) ||
            (source == 1U && (gpio > 0x5FU ||
             ATE430_ResultWakeAllowed(gpio >> 4U, gpio & 15U) == 0U ||
             ((gpio >> 4U) == 4U && ((gpio & 15U) == 3U || (gpio & 15U) == 5U || (gpio & 15U) == 7U)) ||
             gpio == 0x50U ||
             ((gpio >> 4U) == g_ate_diag.trigger.port_index &&
              (gpio & 15U) == g_ate_diag.trigger.pin_index))) ||
            (source == 2U && ((rtc_source != 1U && rtc_source != 2U) ||
             divider < 2UL || divider > 0x100000UL || value == 0UL)) ||
            (source == 3U && (divider < 4UL || divider > 256UL ||
             (divider & (divider - 1UL)) != 0UL || value > 0xFFFUL)))
        {
            goto parameter_error;
        }
        if (source == POWER_WAKE_LPTIM &&
            (mode != 2U || regulator != 2U || lptim_instance != 1U || lptim_type != 1U ||
             lptim_clock != 1U || lptim_event != 1U || lptim_divider == 0U ||
             lptim_divider > 128U || (lptim_divider & (lptim_divider - 1U)) != 0U ||
             value == 0UL || ((value + 1UL) * lptim_divider) < 64UL))
        {
            /* 预留至少64个LSI周期的入睡预算，不修改ATE给定D/ARR。 */
            goto parameter_error;
        }
        if ((FLASH->OPTR1 & (mode == 3U ? FLASH_OPTR1_NRST_STDBY : FLASH_OPTR1_NRST_STOP)) == 0UL ||
            (source == 3U && (FLASH->OPTR1 & (mode == 3U ? FLASH_OPTR1_IWDG_STDBY : FLASH_OPTR1_IWDG_STOP)) == 0UL))
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
            return 0U;
        }
    }
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE || backup_access() == 0U)
    {
        return 0U;
    }
    if (source == 3U)
    {
        uint32_t rtc_clock;
        RCC->BDCR |= RCC_BDCR_LSION;
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY) == 0U) { return 0U; }
        rtc_clock = RCC->BDCR;
        if ((rtc_clock & RCC_BDCR_RTCSEL) == 0UL) { rtc_clock |= RCC_BDCR_RTCSEL_1; }
        rtc_clock |= RCC_BDCR_RTCEN;
        RCC->BDCR = rtc_clock;
        if (wait_bits(&RCC->BDCR, RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN,
                      rtc_clock & (RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN)) == 0U) { return 0U; }
    }
    EXTI->IMR = 0UL;
    EXTI->EMR = 0UL;
    EXTI->RTSR = 0UL;
    EXTI->FTSR = 0UL;
    EXTI->PR = source == POWER_WAKE_LPTIM ? 0x00FFFFFFUL : 0x0FFFFFFFUL;
    PWR->CR3 &= ~(PWR_CR3_EWUP | PWR_CR3_RRS);
    PWR->SCR = PWR_SCR_CSBF | PWR_SCR_CWUF;
    RCC->CSR |= RCC_CSR_RMVF;
    if (source != 2U && source != POWER_WAKE_LPTIM && selector != 6U)
    {
        /* NRST后RTC可能仍在运行。屏蔽旧闹钟，不能替代GPIO/IWDG唤醒。 */
        if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF) == 0U)
        {
            return 0U;
        }
        RTC->CRH = 0UL;
        if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF) == 0U)
        {
            return 0U;
        }
    }
    if (source == 2U && rtc_prepare(rtc_source, divider, value) == 0U)
    {
        return 0U;
    }
    if (source == 1U)
    {
        uint32_t pin = gpio & 15U;
        wake_gpio = (GPIO_TypeDef *)(GPIOA_BASE + (uint32_t)(gpio >> 4U) * 0x400UL);
        wake_gpio->MODER &= ~(3UL << (pin * 2UL));
        wake_gpio->PUPDR &= ~(3UL << (pin * 2UL));
        RCC->APBENR4 |= RCC_APBENR4_SYSCFGEN;
        MODIFY_REG(SYSCFG->EXTICR[pin / 4UL], 7UL << ((pin % 4UL) * 4UL),
                   (uint32_t)(gpio >> 4U) << ((pin % 4UL) * 4UL));
        event = 1UL << pin;
        if ((wake_gpio->IDR & event) != 0UL)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
            return 0U;
        }
    }
    else if (source == 2U)
    {
        event = 1UL << 17U;
    }
    if (source == 3U)
    {
        RCC->BDCR |= RCC_BDCR_LSION;
        /* 先启动，再设长准备窗口；真实D/R到睡前才提交，避免准备过程吃掉短周期。 */
        POWER_IWDG_KR = 0xCCCCUL;
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY) == 0U ||
            watchdog(256UL, 0xFFFUL) == 0U)
        {
            return 0U;
        }
    }
    identity = (uint32_t)(mode << 4U) | source;
    if (source >= 2U && source <= 4U && (mode == 3U || source != 2U))
    {
        RTC->BKPDR1 = identity;
        RTC->BKPDR2 = value;
        RTC->BKPDR3 = identity ^ value ^ POWER_CHECK;
        RTC->BKPDR0 = POWER_MARKER;
        __DSB();
        if (RTC->BKPDR0 != POWER_MARKER || RTC->BKPDR1 != identity ||
            RTC->BKPDR2 != value || RTC->BKPDR3 != (identity ^ value ^ POWER_CHECK))
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
            return 0U;
        }
    }
    quiet_peripherals(gpio, rtc_source);
    if (selector == 6U)
    {
        gpio_wake_time_prepare();
    }
    if (source == POWER_WAKE_LPTIM && lptim_wake_prepare(lptim_divider, (uint16_t)value) == 0U)
    {
        return 0U;
    }
    /* MR电压只设置MR_VSEL。Stop1 LPR/Standby DLPR保持芯片默认1.15/0.8V。 */
    MODIFY_REG(PWR->CR1, PWR_CR1_MR_VSEL | PWR_CR1_LPMS_ACTIVE,
               voltage == 2U ? PWR_CR1_MR_VSEL : 0UL);
    if (wait_bits(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY) == 0U)
    {
        return 0U;
    }
    if (regulator == 2U)
    {
        /* LPR活动态HCLK必须低于2MHz，先8M/8=1MHz，不能在8MHz直接关MR。 */
        MODIFY_REG(RCC->CR, RCC_CR_HSIDIV, 3UL << RCC_CR_HSIDIV_Pos);
        SystemCoreClock = 1000000UL;
    }
    MODIFY_REG(PWR->CR1, PWR_CR1_MR_VSEL | PWR_CR1_LPMS_ACTIVE | PWR_CR1_VR_MODE_SLP |
               PWR_CR1_LPMS_SLP, (voltage == 2U ? PWR_CR1_MR_VSEL : 0UL) |
               (regulator == 2U ? PWR_CR1_LPMS_ACTIVE | PWR_CR1_VR_MODE_SLP : 0UL) |
               ((mode == 3U || selector == 3U || selector == 4U) ? PWR_CR1_LPMS_SLP : 0UL));
    if (selector == 4U)
    {
        PWR->CR3 |= PWR_CR3_RRS;
    }
    SCB->SCR &= ~SCB_SCR_SEVONPEND_Msk;
    if (selector == 1U || selector == 5U)
    {
        SCB->SCR &= ~SCB_SCR_SLEEPDEEP_Msk;
    }
    else
    {
        SCB->SCR |= SCB_SCR_SLEEPDEEP_Msk;
    }
    /* 六字节已完整接收，GPIO/稳压均准备好；先建立MR RUN频率再做最终门控。
     * 避免公共SetClock重置时钟门控，或GPIO关钟后再访问端口。 */
    if (selector == 5U && regulator == 1U)
    {
        if (ATE430_PowerRunClock(voltage == 2U ? 1U : 0U) == 0U)
        {
            return 0U;
        }
    }
    /* ON只开合法总线时钟，不写定时器CEN/ADC ADEN/WWDG WDGA等功能启动位。
     * OFF关GPIO门控，PWR时钟保留用于电源模式切换；80唤醒完全沿用原路径。 */
    if (selector != 0x80U && selector != 6U && apply_peripheral_clocks(peripherals) == 0U)
    {
        return 0U;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_ENTER_SLEEP);
    __disable_irq();
    __SEV();
    __WFE(); /* 清旧事件后才开放唯一被测来源。 */
    EXTI->RTSR = event;
    if (selector == 6U)
    {
        /* RM13.2.3：事件EMR本身不置PR；本计时项同时开IMR锁存上升沿。
         * NVIC通道关闭、PRIMASK保持1，仍由EMR/WFE唤醒，不执行IRQ来延迟首条STR。
         * 先清旧PR/pending再武装，只允许本次EXTI1，短脉冲回低后PR仍可取证。 */
        NVIC_DisableIRQ(EXTI1_IRQn);
        NVIC_ClearPendingIRQ(EXTI1_IRQn);
        EXTI->PR = event;
        EXTI->IMR = event;
    }
    EXTI->EMR = event;
    if (source == 2U && (RTC->CRL & RTC_CRL_ALRF) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return 0U;
    }
    if (source == 3U)
    {
        if (watchdog(divider, value) == 0U) { return 0U; }
        ATE430_DiagStage(ATE_DIAG_STAGE_ENTER_SLEEP);
        POWER_IWDG_KR = 0xAAAAUL;
    }
    __DSB();
    __ISB();
    if (selector == 5U)
    {
        for (;;) { __NOP(); } /* Run静态测流，无功能HH。 */
    }
    if (source == POWER_WAKE_LPTIM)
    {
        if (lptim_wake_sleep() == 0U) { return 0U; }
    }
    else if (source == 1U || source == 2U)
    {
        if (selector == 6U)
        {
            /* 已高或已经锁存到的提前脉冲均拒绝，不清掉后再伪装成正式唤醒。 */
            if ((GPIOC->IDR & (1UL << 1U)) != 0UL || (EXTI->PR & event) != 0UL)
            {
                ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
                return 0U;
            }
            gpio_wake_time_edge(&GPIOD->BSRR, 1UL << 10U);
        }
        else
        {
            __WFE();
        }
    }
    else
    {
        __WFI();
    }
    if (source == 0U || mode == 3U || (source >= 3U && source != POWER_WAKE_LPTIM))
    {
        /* 纯功耗没有HH；预期复位路径绝不能从睡眠指令返回直接算通过。 */
        if (source != 0U)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        }
        ATE430_IwdgHold(ATE430_IWDG_FAILURE);
    }
    EXTI->EMR = 0UL;
    if (selector == 6U)
    {
        /* PD10已经由醒后首条STR置高。取证与当前PC1电平无关，ATE可在15us比较后释放。 */
        timing_edge = EXTI->PR & event;
        EXTI->IMR = 0UL;
        EXTI->PR = event;
        NVIC_ClearPendingIRQ(EXTI1_IRQn);
    }
    SCB->SCR &= ~SCB_SCR_SLEEPDEEP_Msk;
    if ((selector == 6U && timing_edge == 0UL) ||
        (source == 1U && selector != 6U && (wake_gpio->IDR & event) == 0UL) ||
        (source == 2U && (RTC->CRL & RTC_CRL_ALRF) == 0UL))
    {
        if (selector == 6U) { GPIOD->BSRR = 1UL << 26U; }
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return 0U;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_RESTORE);
    PWR->CR1 &= ~(PWR_CR1_LPMS_ACTIVE | PWR_CR1_MR_VSEL);
    if (wait_bits(&PWR->SR, PWR_SR_MR_RDY, PWR_SR_MR_RDY) == 0U)
    {
        if (selector == 6U) { GPIOD->BSRR = 1UL << 26U; }
        return 0U;
    }
    /* MR稳定后再恢复HSI8MHz；一次性测试不再重开已关闭的接收定时器。 */
    MODIFY_REG(RCC->CR, RCC_CR_HSIDIV, 0UL);
    SystemCoreClock = 8000000UL;
    __enable_irq();
    if (selector == 6U)
    {
        ATE430_DiagStage(ATE_DIAG_STAGE_COMPLETE);
        gpio_wake_time_hold();
    }
    return 1U;

parameter_error:
    ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
    return 0U;
}
