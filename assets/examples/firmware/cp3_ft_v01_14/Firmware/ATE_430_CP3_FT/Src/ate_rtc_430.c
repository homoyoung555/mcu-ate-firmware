#include "ate_rtc_430.h"
#include "ate_diag_430.h"

#ifndef ATE430_HOST_TEST
#include "py32f4xx.h"
#else
#include "rtc_host_430.h"
#endif

#define RTC_EVENTS (RTC_CRL_SECF | RTC_CRL_ALRF | RTC_CRL_OWF)

/* 这是中断工作的必要状态，不是新增的公开诊断缓冲。公开接口仍只有4字节。 */
static volatile uint32_t expected_event;
static volatile uint32_t seen_event;
static volatile uint8_t event_armed;

static uint32_t read_register(volatile uint32_t *reg)
{
#ifdef ATE430_HOST_TEST
    return ATE430_RtcHostRead(reg);
#else
    if (reg == &RTC->CRL || reg == &RTC->CRH)
    {
        (void)*reg;
    }
    return *reg;
#endif
}

static void write_register(volatile uint32_t *reg, uint32_t value)
{
#ifdef ATE430_HOST_TEST
    ATE430_RtcHostWrite(reg, value);
#else
    *reg = value;
    __DSB();
#endif
}

static uint8_t expired(uint16_t start, uint32_t budget, uint32_t *polls)
{
    uint16_t elapsed = (uint16_t)((uint16_t)read_register(&TIM3->CNT) - start);

    if ((uint32_t)elapsed >= budget || *polls == 0UL)
    {
        return 1U;
    }
    (*polls)--;
    return 0U;
}

static uint8_t wait_bits(volatile uint32_t *reg, uint32_t mask, uint32_t expected,
                         uint32_t budget, uint8_t stage, uint8_t error)
{
    uint16_t start = (uint16_t)read_register(&TIM3->CNT);
    uint32_t polls = ATE430_RTC_POLL_LIMIT;

    ATE430_DiagStage(stage);
    while ((read_register(reg) & mask) != expected)
    {
        if ((ATE430_DiagRead() & 0xFFUL) != 0UL)
        {
            return 0U;
        }
        if (expired(start, budget, &polls) != 0U)
        {
            ATE430_DiagFail(error);
            return 0U;
        }
    }
    return 1U;
}

static void control(uint32_t clear_flags, uint8_t configuration)
{
    uint32_t value = read_register(&RTC->CRL);

    /* 事件/RSF为写0清除，其他标志写1保持，避免读改写清掉并发出现的非目标事件。 */
    value |= RTC_EVENTS | RTC_CRL_RSF;
    value &= ~clear_flags;
    value = (configuration != 0U) ? (value | RTC_CRL_CNF) : (value & ~RTC_CRL_CNF);
    write_register(&RTC->CRL, value);
}

static uint8_t synchronize(void)
{
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    control(RTC_CRL_RSF, 0U);
    return wait_bits(&RTC->CRL, RTC_CRL_RSF | RTC_CRL_RTOFF,
                     RTC_CRL_RSF | RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                     ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static void disable_events(void)
{
    NVIC_DisableIRQ(RTC_IRQn);
    NVIC_DisableIRQ(RTC_Alarm_IRQn);
    NVIC_DisableIRQ(TAMPER_IRQn);
    event_armed = 0U;
}

static uint8_t prepare_source(uint8_t source)
{
    uint32_t selection;

    disable_events();
    expected_event = 0UL;
    seen_event = 0UL;
    ATE430_DiagMark(ATE_DIAG_TEST_RTC, source, ATE_DIAG_STAGE_CONFIG);

    write_register(&RCC->APBENR4, read_register(&RCC->APBENR4) | RCC_APBENR4_PWREN);
    write_register(&PWR->CR1, read_register(&PWR->CR1) | PWR_CR1_DBP);
    if (wait_bits(&RCC->APBENR4, RCC_APBENR4_PWREN, RCC_APBENR4_PWREN, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U ||
        wait_bits(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_BDRST);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_BDRST, RCC_BDCR_BDRST, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RCC->BDCR, read_register(&RCC->BDCR) & ~RCC_BDCR_BDRST);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_BDRST, 0UL, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }

    if (source == 1U)
    {
        selection = RCC_BDCR_RTCSEL_1;
        write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_LSION);
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY, ATE430_RTC_LSI_READY_US,
                      ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
    }
    else if (source == 2U)
    {
        selection = RCC_BDCR_RTCSEL_0;
        write_register(&RCC->AHBENR2, read_register(&RCC->AHBENR2) | RCC_AHBENR2_GPIODEN);
        write_register(&GPIOD->MODER, read_register(&GPIOD->MODER) | (3UL << 26U));
        write_register(&GPIOD->PUPDR, read_register(&GPIOD->PUPDR) & ~(3UL << 26U));
        /* ATE已提前向PD13送32.768kHz，使用外部时钟旁路。
         * RCC表R239：BYP=1/RDYSEL=00仍要等2048周期(62.5ms)，超过50ms保护。
         * 在LSE关闭态先设RDYSEL=11，取消晶振稳定计数，再使能LSE。
         * ready仅是配置步骤；后续RSF同步及实际SECF中断仍须全部完成才PASS。 */
        write_register(&RCC->BDCR,
                       (read_register(&RCC->BDCR) & ~(RCC_BDCR_LSE_RDYSEL | RCC_BDCR_LSEON)) |
                       RCC_BDCR_LSE_RDYSEL | RCC_BDCR_LSEBYP);
        write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_LSEON);
        if (wait_bits(&RCC->BDCR, RCC_BDCR_LSERDY, RCC_BDCR_LSERDY, ATE430_RTC_LSE_READY_US,
                      ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
    }
    else
    {
        selection = RCC_BDCR_RTCSEL;
        write_register(&RCC->AHBENR2, read_register(&RCC->AHBENR2) | RCC_AHBENR2_GPIOFEN);
        write_register(&GPIOF->MODER, read_register(&GPIOF->MODER) | (3UL << 2U));
        write_register(&GPIOF->PUPDR, read_register(&GPIOF->PUPDR) & ~(3UL << 2U));
        write_register(&RCC->CR, read_register(&RCC->CR) & ~RCC_CR_HSEON);
        if (wait_bits(&RCC->CR, RCC_CR_HSERDY, 0UL, ATE430_RTC_HSE_READY_US,
                      ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
        write_register(&RCC->CR, read_register(&RCC->CR) | RCC_CR_HSEBYP | RCC_CR_HSEON);
        if (wait_bits(&RCC->CR, RCC_CR_HSERDY, RCC_CR_HSERDY, ATE430_RTC_HSE_READY_US,
                      ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
        {
            return 0U;
        }
        write_register(&RCC->CCIPR2,
                       (read_register(&RCC->CCIPR2) & ~RCC_CCIPR2_RTC_HSEDIV_SEL) |
                       RCC_CCIPR2_RTC_HSEDIV_SEL_0);
        if (wait_bits(&RCC->CCIPR2, RCC_CCIPR2_RTC_HSEDIV_SEL, RCC_CCIPR2_RTC_HSEDIV_SEL_0,
                      ATE430_RTC_SYNC_US, ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
        {
            return 0U;
        }
    }
    write_register(&RCC->BDCR, (read_register(&RCC->BDCR) & ~RCC_BDCR_RTCSEL) |
                   selection | RCC_BDCR_RTCEN);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN, selection | RCC_BDCR_RTCEN,
                  ATE430_RTC_SYNC_US, ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U ||
        synchronize() == 0U)
    {
        return 0U;
    }

    /* 只比较文档可读且不随计数变化的复位字段。PRL为只写，DIV/CNT为动态，不照搬旧字面值。 */
    if ((read_register(&RTC->CRH) & RTC_EVENTS) != 0UL ||
        (read_register(&RTC->TMPCFGR) & 3UL) != 0UL ||
        (read_register(&RTC->ALRH) & 0xFFFFUL) != 0xFFFFUL ||
        (read_register(&RTC->ALRL) & 0xFFFFUL) != 0xFFFFUL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return 0U;
    }
    write_register(&RTC->TMPCSR, RTC_TMPCSR_CTE | RTC_TMPCSR_CTI);
    return wait_bits(&RTC->TMPCSR, RTC_TMPCSR_TPIE | RTC_TMPCSR_TEF | RTC_TMPCSR_TIF, 0UL,
                     ATE430_RTC_SYNC_US, ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

void RTC_IRQHandler(void)
{
    uint32_t status;
    uint32_t active;

    /* 每个子步骤只收一个IRQ；异常/伪中断也先屏蔽，避免IRQ风暴饿死主流程超时。 */
    NVIC_DisableIRQ(RTC_IRQn);
    if (event_armed == 0U)
    {
        return;
    }
    status = read_register(&RTC->CRL);
    active = status & read_register(&RTC->CRH) & RTC_EVENTS;
    if ((status & RTC_CRL_RTOFF) == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        return;
    }
    if (active != expected_event)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_SOURCE);
        return;
    }
    control(active, 0U);
    seen_event = active;
}

static uint8_t run_event(uint32_t counter, uint32_t alarm, uint32_t event, uint32_t budget)
{
    uint16_t start;
    uint32_t polls = ATE430_RTC_POLL_LIMIT;

    NVIC_DisableIRQ(RTC_IRQn);
    event_armed = 0U;
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RTC->CRH, 0UL);
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    control(0UL, 1U);
    if (wait_bits(&RTC->CRL, RTC_CRL_CNF, RTC_CRL_CNF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_OPERATION);
    write_register(&RTC->PRLH, 0UL);
    write_register(&RTC->PRLL, 1UL);
    write_register(&RTC->CNTH, counter >> 16U);
    write_register(&RTC->CNTL, counter & 0xFFFFUL);
    write_register(&RTC->ALRH, alarm >> 16U);
    write_register(&RTC->ALRL, alarm & 0xFFFFUL);

    /* 先清旧硬件/软件状态，再提交CNF；提交后绝不清seen_event或新事件位。 */
    expected_event = event;
    seen_event = 0UL;
    control(RTC_EVENTS, 1U);
    NVIC_ClearPendingIRQ(RTC_IRQn);
    NVIC_SetPriority(RTC_IRQn, 0U);
    control(0UL, 0U);
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    /* RTOFF等待期间若已产生真实事件，保留pending，开IRQ后仍须进入实际ISR。 */
    event_armed = 1U;
    write_register(&RTC->CRH, event);
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_MONITOR);
    start = (uint16_t)read_register(&TIM3->CNT);
    NVIC_EnableIRQ(RTC_IRQn);
    while (seen_event != event)
    {
        if ((ATE430_DiagRead() & 0xFFUL) != 0UL)
        {
            return 0U;
        }
        if (expired(start, budget, &polls) != 0U)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_TIMEOUT);
            return 0U;
        }
    }
    event_armed = 0U;
    /* ISR清标志后也遵守RTOFF写保护，再写CRH，不能假设APB写已跨域完成。 */
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF, ATE430_RTC_SYNC_US,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RTC->CRH, 0UL);
    return (ATE430_DiagRead() & 0xFFUL) == 0UL;
}

uint8_t ATE430_RtcRun(uint8_t mode, uint8_t trigger_port, uint8_t trigger_pin)
{
    uint8_t passed = 0U;

    ATE430_DiagMark(ATE_DIAG_TEST_RTC, 0U, ATE_DIAG_STAGE_PARAMETERS);
    if (mode > 3U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
        return 0U;
    }
    if ((ATE430_DiagRead() & 0xFFUL) != 0UL)
    {
        return 0U;
    }
    if (((mode & 1U) != 0U && trigger_port == 5U && trigger_pin == 1U) ||
        ((mode & 2U) != 0U && trigger_port == 3U && trigger_pin == 13U) ||
        SystemCoreClock != 8000000UL || __get_PRIMASK() != 0UL ||
        (read_register(&RCC->CFGR1) & (RCC_CFGR1_SWS | RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1)) !=
        RCC_CFGR1_SWS_HSISYS)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }

    /* 公共初始化保证HSI8M/PCLK1不分频；TIM3独立于被测RTC，用作1us超时计数。 */
    write_register(&RCC->APBENR1, read_register(&RCC->APBENR1) | RCC_APBENR1_TIM3EN);
    write_register(&TIM3->CR1, 0UL);
    write_register(&TIM3->DIER, 0UL);
    write_register(&TIM3->PSC, 7UL);
    write_register(&TIM3->ARR, 0xFFFFUL);
    write_register(&TIM3->CNT, 0UL);
    write_register(&TIM3->EGR, TIM_EGR_UG);
    write_register(&TIM3->SR, 0UL);
    write_register(&TIM3->CR1, TIM_CR1_URS | TIM_CR1_CEN);

    if (prepare_source(1U) == 0U ||
        run_event(0xFFFFFFFAUL, 0xFFFFFFFFUL, RTC_CRL_OWF, ATE430_RTC_OVERFLOW_US) == 0U)
    {
        goto finish;
    }
    if ((mode & 2U) != 0U)
    {
        if (prepare_source(2U) == 0U ||
            run_event(0xFFFFFFFAUL, 0xFFFFFFFFUL, RTC_CRL_SECF, ATE430_RTC_SECOND_US) == 0U)
        {
            goto finish;
        }
    }
    if ((mode & 1U) != 0U)
    {
        if (prepare_source(3U) == 0U ||
            run_event(0x55555500UL, 0x55555555UL, RTC_CRL_ALRF, ATE430_RTC_ALARM_US) == 0U ||
            run_event(0xAAAAAA55UL, 0xAAAAAAAAUL, RTC_CRL_ALRF, ATE430_RTC_ALARM_US) == 0U)
        {
            goto finish;
        }
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_RESTORE);
    passed = 1U;

finish:
    disable_events();
    write_register(&TIM3->CR1, read_register(&TIM3->CR1) & ~TIM_CR1_CEN);
    return passed;
}
