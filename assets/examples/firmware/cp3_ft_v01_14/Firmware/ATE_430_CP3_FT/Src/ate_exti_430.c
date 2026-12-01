#include "ate_stage430.h"

static volatile uint32_t exti_selected;
static volatile uint32_t exti_seen;
static volatile uint8_t exti_armed;
static const IRQn_Type exti_irqs[7] =
{
    EXTI0_IRQn, EXTI1_IRQn, EXTI2_IRQn, EXTI3_IRQn,
    EXTI4_IRQn, EXTI9_5_IRQn, EXTI15_10_IRQn
};

static void stop_exti(void)
{
    uint8_t i;
    exti_armed = 0U;
    EXTI->IMR &= ~exti_selected;
    for (i = 0U; i < 7U; i++)
    {
        NVIC_DisableIRQ(exti_irqs[i]);
    }
}

uint8_t ATE430_ExtiRun(void)
{
    uint8_t pins[7];
    uint8_t count = ATE_ReceiveByte();
    uint8_t i;
    uint8_t groups = 0U;
    uint16_t start;
    uint32_t polls = ATE430_CLOCK_POLL_LIMIT;
    exti_selected = 0UL;
    exti_seen = 0UL;
    exti_armed = 0U;
    ATE430_DiagMark(ATE_DIAG_TEST_EXTI, 0U, ATE_DIAG_STAGE_PARAMETERS);
    if (count == 0U || count > 7U)
    {
        return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
    }
    for (i = 0U; i < count; i++)
    {
        pins[i] = ATE_ReceiveByte();
    }
    for (i = 0U; i < count; i++)
    {
        uint8_t port = pins[i] >> 4U;
        uint8_t pin = pins[i] & 15U;
        uint8_t group = pin < 5U ? pin : (pin < 10U ? 5U : 6U);
        /* 14沿用原EXTI帧：1x=A、2x=B...；不同于PWR的0x=A。
         * 不借迁移默改旧帧含义。扩展到E/F，仍每IRQ组最多一脚。 */
        if (port < 1U || port > 6U || (groups & (1U << group)) != 0U)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_PARAMETER);
        }
        if (ATE430_StagePinAllowed(port - 1U, pin) == 0U)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_RESOURCE);
        }
        groups |= (uint8_t)(1U << group);
        exti_selected |= 1UL << pin;
    }
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE)
    {
        return 0U;
    }
    ATE430_StageTimerStart();
    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    RCC->APBENR4 |= RCC_APBENR4_SYSCFGEN;
    (void)RCC->APBENR4;
    stop_exti();
    EXTI->RTSR &= ~exti_selected;
    EXTI->FTSR &= ~exti_selected;
    EXTI->EMR &= ~exti_selected;
    for (i = 0U; i < count; i++)
    {
        uint8_t port = (pins[i] >> 4U) - 1U;
        uint8_t pin = pins[i] & 15U;
        uint32_t shift = (pin % 4U) * 4U;
        GPIO_TypeDef *gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[port];
        MODIFY_REG(gpio->MODER, 3UL << (pin * 2U), 0UL);
        MODIFY_REG(gpio->PUPDR, 3UL << (pin * 2U), 2UL << (pin * 2U));
        /* 430的EXTICR端口字段实际3位，不能复制420的4位写掩码。 */
        MODIFY_REG(SYSCFG->EXTICR[pin / 4U], 7UL << shift, (uint32_t)port << shift);
        if ((gpio->IDR & (1UL << pin)) != 0UL)
        {
            return ATE430_StageFail(ATE_DIAG_ERROR_SOURCE);
        }
    }
    EXTI->PR = exti_selected;
    for (i = 0U; i < 7U; i++)
    {
        NVIC_ClearPendingIRQ(exti_irqs[i]);
        NVIC_SetPriority(exti_irqs[i], 1U);
        if ((groups & (1U << i)) != 0U)
        {
            NVIC_EnableIRQ(exti_irqs[i]);
        }
    }
    EXTI->RTSR |= exti_selected;
    exti_armed = 1U;
    __DMB();
    EXTI->IMR |= exti_selected;
    start = (uint16_t)TIM3->CNT;
    ATE430_DiagStage(ATE_DIAG_STAGE_MONITOR);
    while ((exti_seen & exti_selected) != exti_selected)
    {
        if (ATE430_StageExpired(start, 20000UL, &polls) != 0U)
        {
            stop_exti();
            return ATE430_StageFail(ATE_DIAG_ERROR_TIMEOUT);
        }
    }
    stop_exti();
    return 1U;
}

static void record_exti(uint32_t group_mask)
{
    uint32_t pending = EXTI->PR & EXTI->IMR & exti_selected & group_mask;
    if (pending != 0UL)
    {
        EXTI->PR = pending;
        if (exti_armed != 0U)
        {
            /* 同一优先级ISR逐线锁存；重复沿不能补齐另一条未到的线。 */
            exti_seen |= pending;
        }
    }
}
void EXTI0_IRQHandler(void) { record_exti(1UL); }
void EXTI1_IRQHandler(void) { record_exti(2UL); }
void EXTI2_IRQHandler(void) { record_exti(4UL); }
void EXTI3_IRQHandler(void) { record_exti(8UL); }
void EXTI4_IRQHandler(void) { record_exti(16UL); }
void EXTI9_5_IRQHandler(void) { record_exti(0x3E0UL); }
void EXTI15_10_IRQHandler(void) { record_exti(0xFC00UL); }
