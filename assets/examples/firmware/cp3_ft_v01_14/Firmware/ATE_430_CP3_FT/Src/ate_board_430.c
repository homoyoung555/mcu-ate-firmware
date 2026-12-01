#include "ate_board_430.h"
#include "ate_iwdg_430.h"
#include "ate_cp1_430.h"
#include "ate_stage430.h"
#include "ate_comp_430.h"
#include "ate_dac_430.h"

/* 这个普通4字节变量占用0x20000004；其余RW/ZI从8字节边界开始，
 * 既不额外预留诊断空间，也不降低启动栈的8字节对齐要求。 */
uint32_t SystemCoreClock
    __attribute__((section(".data.ate_clock_430"), aligned(4))) = 8000000UL;

static GPIO_TypeDef *trigger_gpio;
static uint8_t trigger_pin;

void SystemInit(void)
{
    uint8_t action;

    /* POWER先识别自身RTC/IWDG/NRST阶段，再交给普通Run IWDG续测。
     * 两者均先于BOOT/CRT取证；早期调用链不依赖普通RW/ZI。 */
    SCB->VTOR = FLASH_BASE;
    action = ATE430_Cp1PowerEarlyBoot();
    if (action == ATE430_IWDG_NORMAL)
    {
        action = ATE430_IwdgEarlyBoot();
    }
    if (action != ATE430_IWDG_NORMAL)
    {
        ATE430_IwdgHold(action);
    }
    ATE430_DiagBoot();

#if (__FPU_PRESENT == 1) && (__FPU_USED == 1)
    SCB->CPACR |= (0xFUL << 20);
#endif

    SCB->VTOR = FLASH_BASE;
}

void SystemCoreClockUpdate(void)
{
    static const uint32_t hsi_frequency[4] =
    {
        8000000UL, 16000000UL, 24000000UL, 48000000UL
    };

    static const uint8_t ahb_shift[16] =
    {
        0U, 0U, 0U, 0U, 0U, 0U, 0U, 0U,
        1U, 2U, 3U, 4U, 6U, 7U, 8U, 9U
    };

    uint32_t hsi_choice;
    uint32_t hsi_divider;
    uint32_t ahb_choice;

    /* 此更新接口用于公共HSI切换。原外设函数保留各自的时钟处理流程。
     * 不在这里猜测其他时钟源的频率。 */
    if ((RCC->CFGR1 & RCC_CFGR1_SWS) != RCC_CFGR1_SWS_HSISYS)
    {
        SystemCoreClock = 0UL;
        return;
    }

    hsi_choice = (RCC->ICSCR & RCC_ICSCR_HSI_FS) >> RCC_ICSCR_HSI_FS_Pos;
    hsi_divider = (RCC->CR & RCC_CR_HSIDIV) >> RCC_CR_HSIDIV_Pos;
    ahb_choice = (RCC->CFGR1 & RCC_CFGR1_HPRE) >> RCC_CFGR1_HPRE_Pos;

    SystemCoreClock = hsi_frequency[hsi_choice];
    SystemCoreClock >>= hsi_divider;
    SystemCoreClock >>= ahb_shift[ahb_choice];
}

/* 此适配层只解释430当前实际接入的公共流程，不改420共享源码。 */
static uint8_t diagnostic_test(uint8_t command)
{
    switch (command)
    {
        case 0x09U:
        case 0x0AU:
            return ATE_DIAG_TEST_CLOCK;

        case 0x08U:
        case 0x0BU:
        case 0x0CU:
        case 0x0DU:
        case 0x0EU:
        case 0x0FU:
        case 0x10U:
        case 0x11U:
        case 0x12U:
        case 0x13U:
        case 0x14U:
        case 0x15U:
        case 0x16U:
        case 0x17U:
        case 0x18U:
        case 0x19U:
        case 0x1AU:
        case 0x1BU:
        case 0xF0U:
        case 0xF1U:
        case 0xF2U:
        case 0xF3U:
        case 0xF4U:
            return command;

        default:
            /* 非法命令不截断成已登记测试身份，错误留公共阶段和ATE日志。 */
            return ATE_DIAG_TEST_FRAMEWORK;
    }
}

void ATE430_RecordCoreError(ATE_Error error)
{
    switch (error)
    {
        case ATE_ERROR_NONE:
            return;

        case ATE_ERROR_TRIGGER_CONFIG:
        case ATE_ERROR_GROUP:
        case ATE_ERROR_UNKNOWN_COMMAND:
        case ATE_ERROR_PARAMETER:
            ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
            break;

        case ATE_ERROR_SEQUENCE:
        case ATE_ERROR_GROUP_READBACK:
            ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
            break;

        case ATE_ERROR_CLOCK_CONFIG:
        default:
            /* clock内部已写更具体错误时，首错锁存使这里不会覆盖它。 */
            ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
            break;
    }
}

static void mark_receive_wait(void)
{
    if (g_ate_diag.stage == ATE_STAGE_COMMAND)
    {
        ATE430_DiagMark(ATE_DIAG_TEST_FRAMEWORK, 0U,
                       ATE_DIAG_STAGE_COMMAND);
    }
    else if (g_ate_diag.stage == ATE_STAGE_GROUP)
    {
        ATE430_DiagMark(ATE_DIAG_TEST_FRAMEWORK, 0U,
                       ATE_DIAG_STAGE_PARAMETERS);
    }
    else
    {
        ATE430_DiagMark(diagnostic_test(g_ate_diag.command), 0U,
                       ATE_DIAG_STAGE_PARAMETERS);
    }
}

static uint8_t trigger_level(void)
{
    return (uint8_t)((trigger_gpio->IDR >> trigger_pin) & 1UL);
}

static uint32_t timer_clock_hz(void)
{
    uint32_t apb_choice;

    /* 与已验证的公共规则相同：APB不分频时TIM=PCLK，其他档位TIM=2*PCLK。 */
    apb_choice = (RCC->CFGR1 & RCC_CFGR1_PPRE1) >> RCC_CFGR1_PPRE1_Pos;

    if (apb_choice < 4UL)
    {
        return SystemCoreClock;
    }

    return SystemCoreClock >> (apb_choice - 4UL);
}

void ATE430_RefreshReceiveTimer(void)
{
    uint32_t timer_frequency;

    /* 必须在没有接收字节时调用，避免半帧中途改变采样间隔。 */
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->DIER = 0UL;

    timer_frequency = timer_clock_hz();
    TIM2->PSC = 0UL;
    TIM2->ARR = ATE_TimerReload(timer_frequency);
    TIM2->CNT = 0UL;
    TIM2->EGR = TIM_EGR_UG;

    /* UG可能置更新标志，清掉它及NVIC挂起，防止启动后立即错误采样。 */
    TIM2->SR = 0UL;
    NVIC_ClearPendingIRQ(TIM2_IRQn);

    TIM2->CR1 = TIM_CR1_URS;
    TIM2->DIER = TIM_DIER_UIE;

    g_ate_diag.timer_clock_hz = timer_frequency;
    g_ate_diag.timer_arr = TIM2->ARR;
}

ATE_Error ATE_PlatformSetClock(uint8_t frequency_choice)
{
    static const uint32_t trim_address[4] =
    {
        0x1FFF1A80UL,
        0x1FFF1A84UL,
        0x1FFF1A8CUL,
        0x1FFF1A90UL
    };

    uint32_t trim_word;
    uint32_t frequency_bits;
    uint8_t previous_stage;

    previous_stage = (uint8_t)(ATE430_DiagRead() >> 8);

    if (frequency_choice < 1U || frequency_choice > 4U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
        return ATE_ERROR_CLOCK_CONFIG;
    }

    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    trim_word = *(volatile const uint32_t *)trim_address[frequency_choice - 1U];

    if (trim_word == 0xFFFFFFFFUL)
    {
        /* 不把未写入的FFFF当作有效校准值加载。 */
        ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
        return ATE_ERROR_CLOCK_CONFIG;
    }

    TIM2->CR1 &= ~TIM_CR1_CEN;

    /* 先放宽Flash等待周期，再提高频率；降频后才缩短等待周期。 */
    MODIFY_REG(FLASH->ACR, FLASH_ACR_LATENCY_Msk, 1UL << FLASH_ACR_LATENCY_Pos);

    SET_BIT(RCC->CR, RCC_CR_HSION);

    if (ATE430_WaitRegister(&RCC->CR, RCC_CR_HSIRDY, RCC_CR_HSIRDY,
                            ATE430_CLOCK_POLL_LIMIT,
                            ATE_DIAG_STAGE_CLOCK_READY,
                            ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return ATE_ERROR_CLOCK_CONFIG;
    }

    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_SW, RCC_CFGR1_SW_HSISYS);

    if (ATE430_WaitRegister(&RCC->CFGR1, RCC_CFGR1_SWS,
                            RCC_CFGR1_SWS_HSISYS, ATE430_CLOCK_POLL_LIMIT,
                            ATE_DIAG_STAGE_SYNC,
                            ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return ATE_ERROR_CLOCK_CONFIG;
    }

    MODIFY_REG(RCC->CR, RCC_CR_HSIDIV, 0UL);
    MODIFY_REG(RCC->CFGR1, RCC_CFGR1_HPRE | RCC_CFGR1_PPRE1, 0UL);

    frequency_bits = (uint32_t)(frequency_choice - 1U) << RCC_ICSCR_HSI_FS_Pos;
    MODIFY_REG(RCC->ICSCR, RCC_ICSCR_HSI_FS | 0xFFFFUL,
               frequency_bits | (trim_word & 0xFFFFUL));

    __DSB();
    __ISB();

    if (frequency_choice != 4U)
    {
        MODIFY_REG(FLASH->ACR, FLASH_ACR_LATENCY_Msk, 0UL);
    }

    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    SystemCoreClockUpdate();
    ATE430_RefreshReceiveTimer();
    g_ate_diag.current_clock_choice = frequency_choice;
    ATE430_DiagStage(previous_stage);

    return ATE_ERROR_NONE;
}

ATE_Error ATE_PlatformInitialize(const ATE_Trigger *trigger)
{
    ATE_Error error;

    /* 触发脚配置为输入也会破坏SWD复用，必须在任何GPIO操作之前拒绝冲突。 */
    if (ATE430_ResultTriggerAllowed(trigger->port_index, trigger->pin_index) == 0U)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return ATE_ERROR_TRIGGER_CONFIG;
    }

    /* 不初始化所有IO，避免影响板上其余测试信号及调试连接。 */
    SET_BIT(RCC->AHBENR2, RCC_AHBENR2_GPIOAEN | RCC_AHBENR2_GPIOBEN |
                        RCC_AHBENR2_GPIOCEN | RCC_AHBENR2_GPIODEN |
                        RCC_AHBENR2_GPIOEEN | RCC_AHBENR2_GPIOFEN);
    (void)RCC->AHBENR2;

    trigger_gpio = (GPIO_TypeDef *)ATE_PlatformPinProfile()->gpio_base[trigger->port_index];
    trigger_pin = trigger->pin_index;

    MODIFY_REG(trigger_gpio->MODER, 3UL << (trigger_pin * 2U), 0UL);
    MODIFY_REG(trigger_gpio->PUPDR, 3UL << (trigger_pin * 2U),
               2UL << (trigger_pin * 2U));

    SET_BIT(RCC->APBENR1, RCC_APBENR1_TIM2EN | RCC_APBENR1_TIM3EN);
    SET_BIT(RCC->APBRSTR1, RCC_APBRSTR1_TIM2RST | RCC_APBRSTR1_TIM3RST);
    CLEAR_BIT(RCC->APBRSTR1, RCC_APBRSTR1_TIM2RST | RCC_APBRSTR1_TIM3RST);

    TIM3->PSC = 0UL;
    TIM3->ARR = 0xFFFFUL;
    TIM3->CR1 = TIM_CR1_URS;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR = 0UL;

    /* 优先级0与420验证版的接收中断一致。 */
    NVIC_DisableIRQ(TIM2_IRQn);
    NVIC_SetPriority(TIM2_IRQn, 0U);

    error = ATE_PlatformSetClock(1U);

    if (error != ATE_ERROR_NONE)
    {
        return error;
    }

    ATE_ReceiverReset(&g_ate_receiver);
    NVIC_EnableIRQ(TIM2_IRQn);

    return ATE_ERROR_NONE;
}

static void delay_100us(void)
{
    uint32_t required_ticks;

    /* 上电握手继续用TIM3做100us延时，与420旧start()保持相同职责。 */
    required_ticks = timer_clock_hz() / 10000UL;
    TIM3->CR1 &= ~TIM_CR1_CEN;
    TIM3->CNT = 0UL;
    TIM3->CR1 |= TIM_CR1_CEN;

    while (TIM3->CNT < required_ticks)
    {
        /* 等待计数，不使用不确定的空循环延时。 */
    }

    TIM3->CR1 &= ~TIM_CR1_CEN;
    TIM3->CNT = 0UL;
}

void ATE_PlatformWaitHandshake(void)
{
    ATE430_DiagMark(ATE_DIAG_TEST_FRAMEWORK, 0U, ATE_DIAG_STAGE_COMMAND);

    /* 对应旧 key_init() 末尾：先等待触发脚为低。 */
    while (trigger_level() != 0U)
    {
    }

    /* 对应旧 start() 的三个100us延时及低→高→低检测顺序。 */
    delay_100us();

    while (trigger_level() != 0U)
    {
    }

    delay_100us();

    while (trigger_level() == 0U)
    {
    }

    delay_100us();

    while (trigger_level() != 0U)
    {
    }
}

/* 仅Clock Check的PLL输出期间启用。所有阻塞接收阶段都必须检查，
 * 避免等下一字节/错误前导/帧尾时漏掉长时间掉锁。普通测试为快速空分支。 */
static uint8_t receive_clock_alive(void)
{
    if (ATE430_ClockMonitorPoll() != 0U) { return 1U; }
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->DIER = 0UL;
    TIM2->SR = 0UL;
    NVIC_ClearPendingIRQ(TIM2_IRQn);
    return 0U;
}

uint8_t ATE_PlatformReceiveByte(void)
{
    uint8_t received;

    /* 只在完整字节接收之前打点，不在TIM采样ISR或每个位中写SRAM。 */
    if (receive_clock_alive() == 0U) { return 0U; }
    if (ATE430_ClockMonitorActive() == 0U && ATE430_CompOutputActive() == 0U && ATE430_DacOutputActive() == 0U) { mark_receive_wait(); }

    for (;;)
    {
        TIM2->CR1 &= ~TIM_CR1_CEN;
        TIM2->CNT = 0UL;
        TIM2->SR = 0UL;
        NVIC_ClearPendingIRQ(TIM2_IRQn);
        ATE_ReceiverReset(&g_ate_receiver);

        /* 测试项可显式修改TIM2，诊断记录读取实际值，但不覆盖它的配置。 */
        g_ate_diag.timer_clock_hz = timer_clock_hz();
        g_ate_diag.timer_arr = TIM2->ARR;

        /* 沿用旧TIM_catch：若入口已经为高，直接开始计时；
         * 不新增“必须先看到一次低电平”的条件。 */
        while (trigger_level() == 0U)
        {
            if (receive_clock_alive() == 0U) { return 0U; }
        }

        TIM2->CR1 |= TIM_CR1_CEN;

        while (g_ate_receiver.state != ATE_RX_COMPLETE &&
               g_ate_receiver.state != ATE_RX_REJECTED)
        {
            /* TIM2仍按原时序采位；主循环在等待期间检查PLL输出，没有改采样ISR。 */
            if (receive_clock_alive() == 0U) { return 0U; }
        }

        TIM2->CR1 &= ~TIM_CR1_CEN;
        TIM2->CNT = 0UL;

        if (g_ate_receiver.state == ATE_RX_REJECTED)
        {
            g_ate_diag.rejected_preambles++;
            continue;
        }

        received = g_ate_receiver.value;

        /* 最后一位为0时，看到低不能证明整帧已结束。接收完成后再等
         * 原TIM2的一个位周期，覆盖末位余量，再开放下一帧/结果输出。
         * 这替代结果端32768次NOP，普通字节约84us而非毫秒级保护。
         * 只关TIM2更新请求，不影响其他测试中断；退出前清挂起并恢复。 */
        {
            uint32_t old_dier = TIM2->DIER;
            uint32_t polls = ATE430_CLOCK_POLL_LIMIT;
            TIM2->DIER = 0UL;
            TIM2->SR = 0UL;
            TIM2->CR1 |= TIM_CR1_CEN;
            while ((TIM2->SR & TIM_SR_UIF) == 0UL)
            {
                if (receive_clock_alive() == 0U) { return 0U; }
                if (polls-- == 0UL)
                {
                    ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
                    break;
                }
            }
            TIM2->CR1 &= ~TIM_CR1_CEN;
            TIM2->CNT = 0UL;
            TIM2->SR = 0UL;
            NVIC_ClearPendingIRQ(TIM2_IRQn);
            TIM2->DIER = old_dier;
        }

        /* 末位为1的长尾仍须实际回低；ATE在帧尾撤去强驱。 */
        while (trigger_level() != 0U)
        {
            if (receive_clock_alive() == 0U) { return 0U; }
        }

        if (receive_clock_alive() == 0U) { return 0U; }
        return received;
    }
}

void TIM2_IRQHandler(void)
{
    uint8_t sampled_level;

    if ((TIM2->SR & TIM_SR_UIF) == 0UL)
    {
        return;
    }

    TIM2->SR &= ~TIM_SR_UIF;

    /* GPIO在中断入口尽早读取；公共状态机只解析这次已经采到的电平。 */
    sampled_level = trigger_level();
    ATE_ReceiverSample(&g_ate_receiver, sampled_level);
    ATE430_LsiReceiveTick();

    if (g_ate_receiver.state == ATE_RX_COMPLETE ||
        g_ate_receiver.state == ATE_RX_REJECTED)
    {
        TIM2->CR1 &= ~TIM_CR1_CEN;
    }
}

void ATE_PlatformSetStatus(ATE_Status status)
{
    if (status == ATE_STATUS_BUSY)
    {
        ATE430_DiagMark(diagnostic_test(g_ate_diag.command), 0U,
                       ATE_DIAG_STAGE_PARAMETERS);
        return;
    }

    if (status == ATE_STATUS_FAIL)
    {
        ATE430_RecordCoreError(g_ate_diag.error);
        return;
    }

    if (status == ATE_STATUS_PASS)
    {
        /* 由执行体登记的TT/SS继续保留，例如BKP的01/02/03子项。 */
        ATE430_DiagStage(ATE_DIAG_STAGE_COMPLETE);
        ATE430_ResultPublishPass();
    }

    /* BUSY/FAIL已在上面直接返回；默认诊断目标不产生HH。
     * CP/FT仅最终PASS接管本目标两脚，不使用旧PA13/PA14。 */
}

/* LSI监测使用非阻塞接收；不改420共享接收器和已验证的普通字节入口。 */
static uint8_t async_started;

void ATE430_AsyncReceiveBegin(void)
{
    TIM2->CR1 &= ~TIM_CR1_CEN;
    TIM2->CNT = 0UL;
    TIM2->SR = 0UL;
    NVIC_ClearPendingIRQ(TIM2_IRQn);
    ATE_ReceiverReset(&g_ate_receiver);
    async_started = 0U;
}

void ATE430_AsyncReceivePoll(void)
{
    if (async_started == 0U)
    {
        if (trigger_level() != 0U)
        {
            async_started = 1U;
            TIM2->CR1 |= TIM_CR1_CEN;
        }
    }
    else if (g_ate_receiver.state == ATE_RX_REJECTED ||
             (g_ate_receiver.state == ATE_RX_COMPLETE && trigger_level() == 0U))
    {
        /* 非A5字节/错误前导不结束监测；A5由采样ISR记录精确请求点。 */
        ATE430_AsyncReceiveBegin();
    }
}

void ATE430_AsyncReceiveStop(void)
{
    TIM2->CR1 &= ~TIM_CR1_CEN;
    NVIC_ClearPendingIRQ(TIM2_IRQn);
    async_started = 0U;
}
