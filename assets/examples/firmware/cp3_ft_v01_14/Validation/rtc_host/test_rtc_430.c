#include "ate_rtc_430.h"
#include "ate_diag_430.h"
#include "ate_core.h"
#include "ate_platform.h"
#include "rtc_host_430.h"

#include <assert.h>
#include <stdio.h>
#include <string.h>

RtcHostRcc rtc_rcc;
RtcHostPwr rtc_pwr;
RtcHostRtc rtc_peripheral;
RtcHostGpio rtc_gpio_d, rtc_gpio_f;
RtcHostTimer rtc_timer;
uint32_t SystemCoreClock;
volatile ATE_Diagnostics g_ate_diag;

typedef enum
{
    OK, LSI_MISSING, LSE_MISSING, HSE_MISSING, SYNC_MISSING, RTOFF_MISSING,
    CONFIG_REJECTED, TIMER_STOPPED_LSI_MISSING, IRQ_DROPPED, SECOND_ALARM_DROPPED,
    WRONG_IRQ, BAD_RESET, DIVIDER_REJECTED, LSE_READY_NO_CLOCK, LSE_RDYSEL_STUCK
} Fault;
typedef struct { uint32_t source, counter, alarm, divider; } Program;

static Fault fault;
static uint32_t model_us, lse_start_us;
static Program programs[4];
static unsigned int steps, irqs, writes, passed, failed, received, delivery_delay;
static uint8_t nvic_enabled, nvic_pending, in_isr, wrap_timer, sent_mode;
static uint32_t interrupt_mask;

uint32_t ATE430_DiagHostEnterCritical(void)
{
    uint32_t saved = interrupt_mask;
    interrupt_mask = 1U;
    return saved;
}
void ATE430_DiagHostLeaveCritical(uint32_t mask) { interrupt_mask = mask; }
void ATE430_DiagHostBarrier(void) { assert(interrupt_mask == 1U); }
uint32_t ATE430_RtcHostPrimask(void) { return interrupt_mask; }
void ATE430_RtcHostDisableIRQ(int irq) { if (irq == RTC_IRQn) { nvic_enabled = 0U; } }
void ATE430_RtcHostClearPending(int irq)
{
    assert(irq == RTC_IRQn);
    nvic_pending = 0U;
}
void ATE430_RtcHostPriority(int irq, uint32_t priority)
{
    assert(irq == RTC_IRQn && priority == 0U);
}

static void deliver_irq(void)
{
    if (nvic_enabled == 0U || in_isr != 0U || interrupt_mask != 0U || steps == 0U)
    {
        return;
    }
    if (fault == WRONG_IRQ)
    {
        RTC->CRH = (RTC->CRH == RTC_CRL_OWF) ? RTC_CRL_ALRF : RTC_CRL_OWF;
        RTC->CRL |= RTC->CRH;
    }
    if ((RTC->CRH & RTC->CRL & 7UL) != 0UL && fault != IRQ_DROPPED &&
        !(fault == SECOND_ALARM_DROPPED && steps == 3U))
    {
        nvic_pending = 1U;
    }
    if (nvic_pending != 0U)
    {
        nvic_pending = 0U;
        in_isr = 1U;
        irqs++;
        RTC_IRQHandler();
        in_isr = 0U;
    }
}
void ATE430_RtcHostEnableIRQ(int irq)
{
    assert(irq == RTC_IRQn);
    nvic_enabled = 1U;
    /* 最早就绪事件在开NVIC时立即到达，抓“启动后清软件标志”的丢事件问题。 */
    deliver_irq();
}

static uint8_t rtc_accessible(void)
{
    uint32_t selected = RCC->BDCR & RCC_BDCR_RTCSEL;
    if (selected == RCC_BDCR_RTCSEL_0 && fault == LSE_READY_NO_CLOCK) { return 0U; }
    return (RCC->APBENR4 & RCC_APBENR4_PWREN) != 0UL &&
           (PWR->CR1 & PWR_CR1_DBP) != 0UL && (RCC->BDCR & RCC_BDCR_RTCEN) != 0UL &&
           ((selected == RCC_BDCR_RTCSEL_1 && (RCC->BDCR & RCC_BDCR_LSIRDY) != 0UL) ||
            (selected == RCC_BDCR_RTCSEL_0 && (RCC->BDCR & RCC_BDCR_LSERDY) != 0UL) ||
            (selected == RCC_BDCR_RTCSEL && (RCC->CR & RCC_CR_HSERDY) != 0UL));
}

uint32_t ATE430_RtcHostRead(volatile uint32_t *reg)
{
    if (reg == &TIM3->CNT && (TIM3->CR1 & TIM_CR1_CEN) != 0UL)
    {
        if (fault != TIMER_STOPPED_LSI_MISSING)
        {
            TIM3->CNT = (uint16_t)(TIM3->CNT + 1000UL);
            model_us += 1000UL;
        }
        deliver_irq();
    }
    if (reg == &RCC->BDCR)
    {
        if ((RCC->BDCR & RCC_BDCR_LSION) != 0UL && fault != LSI_MISSING &&
            fault != TIMER_STOPPED_LSI_MISSING)
        {
            RCC->BDCR |= RCC_BDCR_LSIRDY;
        }
        if ((RCC->BDCR & RCC_BDCR_LSEON) != 0UL && fault != LSE_MISSING)
        {
            assert((RCC->BDCR & RCC_BDCR_LSEBYP) != 0UL);
            static const uint32_t ready_delay_us[4] = {62500UL,31250UL,125000UL,0UL};
            uint32_t ready_selection = (RCC->BDCR & RCC_BDCR_LSE_RDYSEL) >> 28U;
            if (model_us-lse_start_us >= ready_delay_us[ready_selection])
            {
                RCC->BDCR |= RCC_BDCR_LSERDY;
            }
        }
    }
    if (reg == &RCC->CR)
    {
        RCC->CR &= ~RCC_CR_HSERDY;
        if ((RCC->CR & RCC_CR_HSEON) != 0UL && fault != HSE_MISSING)
        {
            assert((RCC->CR & RCC_CR_HSEBYP) != 0UL);
            RCC->CR |= RCC_CR_HSERDY;
        }
    }
    if (reg == &RTC->CRL)
    {
        if (rtc_accessible() == 0U)
        {
            return 0UL;
        }
        if (delivery_delay != 0U) { delivery_delay--; }
        if (delivery_delay == 0U && fault != RTOFF_MISSING)
        {
            RTC->CRL |= RTC_CRL_RTOFF;
        }
        if (fault != SYNC_MISSING) { RTC->CRL |= RTC_CRL_RSF; }
    }
    if (reg == &RTC->PRLH || reg == &RTC->PRLL)
    {
        /* 文档是只写；不能依赖读回写值，旧字面值检查也不能照搬。 */
        return 0xDEADBEEFUL;
    }
    return *reg;
}

void ATE430_RtcHostWrite(volatile uint32_t *reg, uint32_t value)
{
    uint32_t old = *reg;
    writes++;
    if (reg == &RCC->BDCR && (value & RCC_BDCR_BDRST) == 0UL)
    {
        if (((old ^ value) & (RCC_BDCR_LSEBYP | RCC_BDCR_LSE_RDYSEL)) != 0UL)
        {
            assert((old & RCC_BDCR_LSEON) == 0UL);
        }
        if (fault == LSE_RDYSEL_STUCK) { value &= ~RCC_BDCR_LSE_RDYSEL; }
        if ((old & RCC_BDCR_LSEON) == 0UL && (value & RCC_BDCR_LSEON) != 0UL)
        {
            lse_start_us = model_us;
        }
    }
    if (reg == &RCC->BDCR && (value & RCC_BDCR_BDRST) != 0UL)
    {
        uint32_t old_tpie = RTC->TMPCSR & RTC_TMPCSR_TPIE;
        uint32_t old_crh = RTC->CRH;
        uint32_t old_crl = RTC->CRL;
        memset(&rtc_peripheral, 0, sizeof(rtc_peripheral));
        /* RTC_CR由系统/电源复位，不让模型把BDRST误当所有寄存器的清零。 */
        RTC->CRH = old_crh;
        RTC->CRL = old_crl;
        RTC->PRLL = 0x8000UL;
        RTC->ALRH = RTC->ALRL = 0xFFFFUL;
        RTC->TMPCSR = old_tpie;
        if (fault == BAD_RESET) { RTC->ALRL = 0UL; }
        RCC->BDCR = RCC_BDCR_BDRST;
        return;
    }
    if (reg == &RTC->TMPCSR)
    {
        *reg = value & RTC_TMPCSR_TPIE;
        return;
    }
    if (reg == &RCC->CCIPR2 && fault == DIVIDER_REJECTED)
    {
        return;
    }
    if (reg == &RTC->CRH || reg == &RTC->CRL)
    {
        assert((RTC->CRL & RTC_CRL_RTOFF) != 0UL);
    }
    if (reg == &RTC->CRH)
    {
        RTC->CRL &= ~RTC_CRL_RTOFF;
        delivery_delay = 2U;
    }
    if (reg == &RTC->CRL)
    {
        uint32_t next = (old & value & (7UL | RTC_CRL_RSF)) |
                        (old & RTC_CRL_RTOFF) | (value & RTC_CRL_CNF);
        if (fault == CONFIG_REJECTED) { next &= ~RTC_CRL_CNF; }
        if ((next & RTC_CRL_CNF) != 0UL && (old & RTC_CRL_CNF) == 0UL)
        {
            /* 注入旧硬件事件；必须在提交新配置之前被清除。 */
            next |= 7UL;
        }
        if ((old & RTC_CRL_CNF) != 0UL && (next & RTC_CRL_CNF) == 0UL)
        {
            uint32_t selection = (RCC->BDCR & RCC_BDCR_RTCSEL) >> 8U;
            assert((next & 7UL) == 0UL && steps < 4U);
            programs[steps].source = selection;
            programs[steps].counter = (RTC->CNTH << 16U) | RTC->CNTL;
            programs[steps].alarm = (RTC->ALRH << 16U) | RTC->ALRL;
            programs[steps].divider = (RTC->PRLH << 16U) | RTC->PRLL;
            steps++;
            next &= ~RTC_CRL_RTOFF;
            delivery_delay = 2U;
            /* 提交期间先置真实硬件标志，CPU仍须等RTOFF并进入真实ISR。 */
            next |= (selection == 2UL) ? RTC_CRL_OWF :
                    ((selection == 1UL) ? RTC_CRL_SECF : RTC_CRL_ALRF);
        }
        if (in_isr != 0U)
        {
            /* 模拟ISR标志确认的跨时钟域延迟，主流程不能紧接着盲写CRH。 */
            next &= ~RTC_CRL_RTOFF;
            delivery_delay = 2U;
        }
        *reg = next;
        return;
    }
    if (reg == &RTC->PRLH || reg == &RTC->PRLL || reg == &RTC->CNTH ||
        reg == &RTC->CNTL || reg == &RTC->ALRH || reg == &RTC->ALRL)
    {
        assert((RTC->CRL & RTC_CRL_CNF) != 0UL);
    }
    *reg = value;
    if (reg == &TIM3->CR1 && (value & TIM_CR1_CEN) != 0UL && wrap_timer != 0U)
    {
        TIM3->CNT = 65000UL;
    }
}

uint8_t ATE430_BkpRun(uint8_t mode)
{
    (void)mode;
    assert(0 && "RTC regression unexpectedly dispatched BKP");
    return 0U;
}
uint8_t ATE_ReceiveByte(void) { received++; return sent_mode; }
void ATE_PlatformSetStatus(ATE_Status status)
{
    if (status == ATE_STATUS_BUSY)
    {
        ATE430_DiagMark(ATE_DIAG_TEST_RTC, 0U, ATE_DIAG_STAGE_PARAMETERS);
    }
    else if (status == ATE_STATUS_PASS)
    {
        passed++;
        ATE430_DiagStage(ATE_DIAG_STAGE_COMPLETE);
    }
    else { failed++; }
}

static void setup(Fault selected)
{
    memset(&rtc_rcc, 0, sizeof(rtc_rcc));
    memset(&rtc_pwr, 0, sizeof(rtc_pwr));
    memset(&rtc_peripheral, 0, sizeof(rtc_peripheral));
    RTC->CRL = RTC_CRL_RTOFF;
    memset(&rtc_timer, 0, sizeof(rtc_timer));
    memset(programs, 0, sizeof(programs));
    memset((void *)&g_ate_diag, 0, sizeof(g_ate_diag));
    rtc_gpio_d.MODER = rtc_gpio_f.MODER = 0x55555555UL;
    rtc_gpio_d.PUPDR = rtc_gpio_f.PUPDR = 0xAAAAAAAAUL;
    steps = irqs = writes = passed = failed = received = delivery_delay = 0U;
    nvic_enabled = in_isr = wrap_timer = 0U;
    nvic_pending = 1U;
    interrupt_mask = 0UL;
    SystemCoreClock = 8000000UL;
    fault = selected;
    model_us = lse_start_us = 0UL;
    ATE430_DiagBoot();
}

static void failure(Fault selected, uint8_t mode, uint8_t source, uint8_t error)
{
    uint32_t first;
    setup(selected);
    assert(ATE430_RtcRun(mode, 3U, 10U) == 0U);
    first = ATE430_DiagRead();
    assert((first >> 16U) == (0x1100UL | source));
    assert((first & 0xFFUL) == error);
    assert(nvic_enabled == 0U && (TIM3->CR1 & TIM_CR1_CEN) == 0UL);
    ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
    ATE430_DiagStage(ATE_DIAG_STAGE_COMPLETE);
    assert(ATE430_DiagRead() == first);
}

int main(void)
{
    uint8_t mode;
#ifdef BASELINE_BUG_PROOF
    (void)mode;
    failure(OK, 2U, 2U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    assert(ATE430_DiagRead() == 0x11021102UL && model_us >= 50000UL);
    puts("PASS: V01_08 reproduced LSE 62500us ready versus 50000us software timeout: 11021102");
    return 0;
#endif
    failure(LSE_READY_NO_CLOCK, 2U, 2U, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    failure(LSE_RDYSEL_STUCK, 2U, 2U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    for (mode = 0U; mode <= 3U; mode++)
    {
        unsigned int expected_steps = 1U + ((mode & 2U) != 0U) + 2U * ((mode & 1U) != 0U);
        setup(OK);
        assert(ATE430_RtcRun(mode, 3U, 10U) == 1U);
        assert(steps == expected_steps && irqs == expected_steps);
        assert(programs[0].source == 2UL && programs[0].counter == 0xFFFFFFFAUL);
        assert(nvic_enabled == 0U && RTC->CRH == 0UL && (TIM3->CR1 & TIM_CR1_CEN) == 0UL);
        for (unsigned int i = 0U; i < steps; i++) { assert(programs[i].divider == 1UL); }
        if ((mode & 2U) != 0U)
        {
            assert(programs[1].source == 1UL);
            assert((GPIOD->MODER & (3UL << 26U)) == (3UL << 26U));
        }
        else { assert(GPIOD->MODER == 0x55555555UL); }
        if ((mode & 1U) != 0U)
        {
            unsigned int index = steps - 2U;
            assert(programs[index].source == 3UL && programs[index + 1U].source == 3UL);
            assert(programs[index].counter == 0x55555500UL && programs[index].alarm == 0x55555555UL);
            assert(programs[index + 1U].counter == 0xAAAAAA55UL && programs[index + 1U].alarm == 0xAAAAAAAAUL);
            assert((RCC->CCIPR2 & RCC_CCIPR2_RTC_HSEDIV_SEL) == RCC_CCIPR2_RTC_HSEDIV_SEL_0);
        }
        else { assert(GPIOF->MODER == 0x55555555UL); }
    }

    failure(LSI_MISSING, 0U, 1U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    failure(LSE_MISSING, 2U, 2U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    failure(HSE_MISSING, 1U, 3U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    failure(SYNC_MISSING, 0U, 1U, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    failure(RTOFF_MISSING, 0U, 1U, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    failure(CONFIG_REJECTED, 0U, 1U, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    failure(TIMER_STOPPED_LSI_MISSING, 0U, 1U, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    failure(IRQ_DROPPED, 0U, 1U, ATE_DIAG_ERROR_TIMEOUT);
    failure(SECOND_ALARM_DROPPED, 1U, 3U, ATE_DIAG_ERROR_TIMEOUT);
    failure(WRONG_IRQ, 0U, 1U, ATE_DIAG_ERROR_SOURCE);
    failure(BAD_RESET, 0U, 1U, ATE_DIAG_ERROR_MISMATCH);
    failure(DIVIDER_REJECTED, 1U, 3U, ATE_DIAG_ERROR_SYNC_TIMEOUT);

    setup(IRQ_DROPPED);
    wrap_timer = 1U;
    assert(ATE430_RtcRun(0U, 3U, 10U) == 0U);
    assert((ATE430_DiagRead() & 0xFFUL) == ATE_DIAG_ERROR_TIMEOUT);
    setup(OK);
    assert(ATE430_RtcRun(4U, 3U, 10U) == 0U && writes == 0U);
    setup(OK);
    assert(ATE430_RtcRun(1U, 5U, 1U) == 0U && writes == 0U);
    setup(OK);
    assert(ATE430_RtcRun(2U, 3U, 13U) == 0U && writes == 0U);
    setup(OK);
    interrupt_mask = 1U;
    assert(ATE430_RtcRun(0U, 3U, 10U) == 0U && writes == 0U);
    setup(OK);
    ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
    assert(ATE430_RtcRun(0U, 3U, 10U) == 0U && writes == 0U);

    setup(OK);
    sent_mode = 3U;
    g_ate_diag.trigger.port_index = 3U;
    g_ate_diag.trigger.pin_index = 10U;
    assert(ATE_PlatformRunLegacyCase(0xF0U) == 0U && received == 0U);
    assert(ATE_PlatformRunLegacyCase(0x11U) == 1U);
    assert(received == 1U && passed == 1U && failed == 0U);
    assert(ATE430_DiagRead() == 0x11033200UL);
    setup(IRQ_DROPPED);
    sent_mode = 0U;
    assert(ATE_PlatformRunLegacyCase(0x11U) == 1U);
    assert(passed == 0U && failed == 1U && g_ate_diag.error != ATE_ERROR_NONE);
    puts("PASS: LSE delayed-ready model, missing-clock with RDY high rejected, RDYSEL stuck rejected; RTC modes 00..03, real ISR, early/stale flags, both alarm patterns, IRQ loss/wrong source, timer wrap/freeze, source/sync faults and actual dispatch");
    return 0;
}

/* Other dispatch branches are fixture guards, never used by this RTC suite. */
uint8_t ATE430_StageDispatch(uint8_t command) { (void)command; return 0U; }
uint8_t ATE430_AdcDmaRun(void) { assert(0); return 0U; }
uint8_t ATE430_Cp1PowerRun(void) { assert(0); return 0U; }
uint8_t ATE430_LsiRun(void) { assert(0); return 0U; }
uint8_t ATE430_Cp1Flash(uint8_t rww,uint8_t condition) { (void)rww;(void)condition;assert(0);return 0U; }
uint8_t ATE430_IwdgRun(uint8_t mode) { (void)mode;assert(0);return 0U; }
void ATE430_IwdgHold(uint8_t action) { (void)action;assert(0); }
