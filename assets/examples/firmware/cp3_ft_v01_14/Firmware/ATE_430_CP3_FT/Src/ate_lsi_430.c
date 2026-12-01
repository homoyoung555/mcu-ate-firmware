#include "ate_board_430.h"
#include "ate_cp1_430.h"

#define LSI_MIN_TICKS 407U
#define LSI_MAX_TICKS 610U
#define LSI_EDGE_GUARD 1024U
#define LSI_MIN_WINDOW_TICKS 400000UL /* SPEC: 有效连续监测至少50ms，HSI8MHz。 */

/* 普通TIM2接收器保留原ABI；LSI窗口按相同计数节拍预约采样。 */
void ATE430_LsiReceiveTick(void) { }
void TIM8_CC_IRQHandler(void)
{
    /* 正常窗口不开捕获中断，意外进入不能成为完整覆盖的PASS。 */
    TIM8->DIER = 0UL;
    ATE430_DiagFail(ATE_DIAG_ERROR_LOST_SAMPLE);
}

uint8_t ATE430_LsiRun(void)
{
    volatile ATE_Receiver receiver;
    volatile const uint32_t *input;
    uint32_t input_mask, old_mco, old_tim2_dier, old_tim2_irq, old_tim2_arr, old_mask;
    uint32_t polls = 1000000UL;
    uint16_t previous = 0U, end_time = 0U, rx_due = 0U, last_low = 0U;
    uint16_t sample_time, ticks, start;
    uint8_t have_edge = 0U, have_period = 0U, end_requested = 0U;
    uint8_t tail_complete = 0U;
    uint8_t rx_active = 0U, have_low = 0U, error = 0U;

    ATE430_DiagMark(ATE_DIAG_TEST_LSI_PERIOD, 0U, ATE_DIAG_STAGE_CONFIG);
    if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE) { return 0U; }
    RCC->APBENR4 |= RCC_APBENR4_PWREN;
    PWR->CR1 |= PWR_CR1_DBP;
    if (ATE430_WaitRegister(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP, 1000000UL,
                            ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    { return 0U; }
    RCC->BDCR |= RCC_BDCR_LSION;
    if (ATE430_WaitRegister(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY, 1000000UL,
                            ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    { return 0U; }
    /* 输入已由公共框架校验，读取一次，不再访问FT。 */
    input = (volatile const uint32_t *)
            ((g_ate_diag.trigger.encoded_value & 0xFFFFFFF0UL) + 0x10UL);
    input_mask = 1UL << g_ate_diag.trigger.pin_index;
    ticks = (uint16_t)(TIM2->ARR + 1UL);
    if (ticks == 0U || ticks >= 0x4000U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }
    old_mco = RCC->CFGR1 & (RCC_CFGR1_MCO2SEL | RCC_CFGR1_MCO2PRE);
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_MCO2SEL | RCC_CFGR1_MCO2PRE,
               (5UL << RCC_CFGR1_MCO2SEL_Pos) | (8UL << RCC_CFGR1_MCO2PRE_Pos));

    old_tim2_dier = TIM2->DIER;
    old_tim2_arr = TIM2->ARR;
    old_tim2_irq = NVIC_GetEnableIRQ(TIM2_IRQn);
    old_mask = __get_PRIMASK();
    __disable_irq();
    NVIC_DisableIRQ(TIM2_IRQn);
    NVIC_DisableIRQ(TIM8_CC_IRQn);
    TIM2->DIER = 0UL;
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->CNT = 0UL;
    /* 数据手册P789：TIM2是32位。复用停用的接收定时器计50ms，
     * 更新标志保持到退出，长窗口回绕不会丢失“已满50ms”的资格。
     * 从首个实际捕获被读出后才启动，不把LSI初始化计入有效窗口。 */
    TIM2->CR1 = TIM_CR1_URS;
    TIM2->ARR = LSI_MIN_WINDOW_TICKS - 1UL;
    TIM2->EGR = TIM_EGR_UG;
    TIM2->SR = 0UL;
    NVIC_ClearPendingIRQ(TIM2_IRQn);
    ATE_ReceiverReset(&receiver);
    RCC->APBENR1 |= RCC_APBENR1_TIM8EN;
    RCC->APBRSTR1 |= RCC_APBRSTR1_TIM8RST;
    RCC->APBRSTR1 &= ~RCC_APBRSTR1_TIM8RST;
    TIM8->DIER = 0UL;
    TIM8->CCER = 0UL;
    TIM8->CR1 = TIM_CR1_URS;
    TIM8->PSC = 0UL;
    TIM8->ARR = 0xFFFFUL;
    TIM8->CNT = 0UL;
    TIM8->CCMR1 = TIM_CCMR1_CC1S_0;
    TIM8->TISEL = 7UL << TIM_TISEL_TI1SEL_Pos;
    TIM8->EGR = TIM_EGR_UG;
    TIM8->SR = 0UL;
    NVIC_ClearPendingIRQ(TIM8_CC_IRQn);
    ATE430_DiagStage(ATE_DIAG_STAGE_MONITOR);
    /* 借鉴AE的轮询/UDIS，仍保留全部相邻周期和双边判限。
     * 先开计数、最后开捕获，首沿只建立时间戳，不额外丢弃三个样本。 */
    TIM8->CR1 = TIM_CR1_URS | TIM_CR1_UDIS | TIM_CR1_CEN;
    start = (uint16_t)TIM8->CNT;
    TIM8->SR = 0UL;
    TIM8->CCER = TIM_CCER_CC1E;

    while (error == 0U && tail_complete == 0U)
    {
        uint32_t status = TIM8->SR;
        uint16_t now;
        if ((status & TIM_SR_CC1OF) != 0UL)
        { error = ATE_DIAG_ERROR_LOST_SAMPLE; break; }
        if ((status & TIM_SR_CC1IF) != 0UL)
        {
            uint16_t edge = (uint16_t)TIM8->CCR1;
            /* SR后读CCR清CC1IF，避免SR读改写清掉后来刚到的新捕获。 */
            if ((TIM8->SR & TIM_SR_CC1OF) != 0UL)
            { error = ATE_DIAG_ERROR_LOST_SAMPLE; break; }
            if (have_edge != 0U)
            {
                uint16_t period = (uint16_t)(edge - previous);
                if (period < LSI_MIN_TICKS || period > LSI_MAX_TICKS)
                { error = ATE_DIAG_ERROR_MISMATCH; break; }
                have_period = 1U;
                if (end_requested != 0U && (uint16_t)(edge - end_time) < 0x8000U)
                {
                    if ((TIM2->SR & TIM_SR_UIF) != 0UL)
                    { tail_complete = 1U; break; }
                    /* 已跨过A5采样点，但SPEC窗口未满：把已检查的尾沿
                     * 作为下一周期的参考，避免拿几十ms前的16位时间重判。 */
                    end_time = edge;
                }
            }
            else
            {
                TIM2->CR1 |= TIM_CR1_CEN;
            }
            previous = edge;
            have_edge = 1U;
            polls = 1000000UL;
        }
        /* TIM8的自由计数时钟来自HSI，不依赖LSI是否有边沿。
         * 仍按TIM2原ARR+1预约每个位，只移除IRQ/轮询起表延迟。
         * 截止时间逐位累加，不从本轮处理结束时重新计时，避免累积漂移。 */
        now = (uint16_t)TIM8->CNT;
        if (rx_active != 0U && receiver.state < ATE_RX_COMPLETE &&
            (uint16_t)(now - rx_due) < 0x8000U)
        {
            uint8_t level = (*input & input_mask) != 0UL ? 1U : 0U;
            sample_time = (uint16_t)TIM8->CNT;
            if ((uint16_t)(sample_time - rx_due) >= ticks)
            { error = ATE_DIAG_ERROR_LOST_SAMPLE; break; }
            rx_due = (uint16_t)(rx_due + ticks);
            ATE_ReceiverSample(&receiver, level);
            if (receiver.state == ATE_RX_COMPLETE || receiver.state == ATE_RX_REJECTED)
            {
                if (receiver.state == ATE_RX_COMPLETE && receiver.value == 0xA5U)
                {
                    end_time = sample_time;
                    end_requested = 1U;
                }
            }
        }
        if (end_requested == 0U)
        {
            if (rx_active == 0U)
            {
                uint8_t level = (*input & input_mask) != 0UL ? 1U : 0U;
                uint16_t pin_time = (uint16_t)TIM8->CNT;
                if (level == 0U)
                {
                    last_low = pin_time;
                    have_low = 1U;
                }
                else
                {
                    /* 起始沿在“上次读低、本次读高”之间，以区间中点为参考，
                     * 避免把整段轮询发现延迟叠加到A5每一位的采样相位。 */
                    uint16_t span = have_low != 0U ? (uint16_t)(pin_time - last_low) : 0U;
                    if (span >= ticks)
                    { error = ATE_DIAG_ERROR_LOST_SAMPLE; break; }
                    /* PAT首高为1.5位，后续每位1位；名义中心在1位处。
                     * 提前1/4位预约，给轮询检查/捕获处理留出迟到裕量，
                     * 不改变后续位间距，也不增加发送端等待。 */
                    rx_due = (uint16_t)(pin_time - span / 2U + (ticks * 3U) / 4U);
                    rx_active = 1U;
                }
            }
            else if (receiver.state == ATE_RX_REJECTED ||
                     (receiver.state == ATE_RX_COMPLETE && (*input & input_mask) == 0UL))
            {
                ATE_ReceiverReset(&receiver);
                rx_active = 0U;
                have_low = 0U;
            }
        }
        now = (uint16_t)TIM8->CNT;
        if (((uint16_t)(now - (have_edge != 0U ? previous : start)) > LSI_EDGE_GUARD ||
             polls == 0UL) && (TIM8->SR & TIM_SR_CC1IF) == 0UL)
        { error = ATE_DIAG_ERROR_TIMEOUT; }
        if (polls != 0UL) { polls--; }
    }
    TIM8->CCER = 0UL;
    TIM8->DIER = 0UL;
    TIM8->CR1 &= ~TIM_CR1_CEN;
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->CNT = 0UL;
    TIM2->ARR = old_tim2_arr;
    TIM2->EGR = TIM_EGR_UG;
    TIM2->SR = 0UL;
    TIM2->DIER = old_tim2_dier;
    NVIC_ClearPendingIRQ(TIM2_IRQn);
    NVIC_ClearPendingIRQ(TIM8_CC_IRQn);
    if (old_tim2_irq != 0UL) { NVIC_EnableIRQ(TIM2_IRQn); }
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_MCO2SEL | RCC_CFGR1_MCO2PRE, old_mco);
    __set_PRIMASK(old_mask);
    if (error != 0U)
    { ATE430_DiagFail(error); return 0U; }
    if (have_period != 0U && end_requested != 0U && tail_complete != 0U)
    { ATE430_DiagStage(ATE_DIAG_STAGE_TAIL); return 1U; }
    ATE430_DiagFail(ATE_DIAG_ERROR_COVERAGE);
    return 0U;
}
