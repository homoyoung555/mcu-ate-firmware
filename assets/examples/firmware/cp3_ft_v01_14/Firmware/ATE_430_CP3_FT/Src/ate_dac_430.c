#include "ate_stage430.h"
#include "ate_dac_430.h"

/* 用户2026-11-23决定以RM为准。RM15.4.15：EXTCH00=VOUT_EXT，
 * EXTSRC0/1=CH1/2，EXTEN01=buffer、10=bypass；不猜测00到PAD的连接。
 * 当前按原五参数/测试方案固定EXTCH00，PC0/PC1均释放供ATE辨认和测压。 */
#define DAC_TEST_CR_MASK 0x7FFD7FFDUL
#define DAC_TEST_OC_MASK 0x000007EFUL
#define DAC_TEST_CLK_MASK 0x000001FFUL
#define DAC_TEST_CLK_VALUE 0x000000DAUL /* RM15.4.20：setup2/width3/hold3。 */
#define DAC_VREF_START_US 500UL /* 数据手册表5-37，CL=1uF，最大500us。 */
#define DAC_WAKE_US 10UL       /* 表5-32，buffer ON，CL<=30pF。 */
#define DAC_DIGITAL_US 4UL     /* HCLK/PCLK1固定8MHz，32个APB周期工程裕量。 */

static uint8_t dac_output_active;
static uint8_t dac_session_owned;

static DAC12_TypeDef *dac_at(void)
{
    return (DAC12_TypeDef *)DAC12_BASE;
}

static uint8_t pin_allowed(uint8_t port, uint8_t pin)
{
    return (ATE430_StagePinAllowed(port, pin) != 0U &&
            (g_ate_diag.selected_masks[port] & (1UL << pin)) != 0UL) ? 1U : 0U;
}

static void analog_pin(GPIO_TypeDef *gpio, uint8_t pin)
{
    uint32_t mask = 3UL << ((uint32_t)pin * 2UL);
    MODIFY_REG(gpio->PUPDR, mask, 0UL);
    MODIFY_REG(gpio->MODER, mask, mask);
}

static uint8_t analog_ready(GPIO_TypeDef *gpio, uint8_t pin)
{
    uint32_t mask = 3UL << ((uint32_t)pin * 2UL);
    return ((gpio->MODER & mask) == mask && (gpio->PUPDR & mask) == 0UL) ? 1U : 0U;
}

static uint8_t fail(uint8_t error)
{
    ATE430_DiagFail(error);
    dac_output_active = 0U;
    /* 不接管未知的校准会话；只有本次已取得所有权才撤销本次输出。 */
    if (dac_session_owned != 0U)
    {
        dac_at()->OC &= ~DAC_OC_DAC_EXTEN;
        dac_at()->CR &= ~(DAC_CR_EN1 | DAC_CR_EN2);
    }
    return 0U;
}

static uint8_t wait_us(uint32_t us)
{
    uint16_t start;
    uint32_t polls = 10000UL;
    ATE430_StageTimerStart();
    start = (uint16_t)TIM3->CNT;
    while ((uint16_t)((uint16_t)TIM3->CNT - start) < us)
    {
        if (polls-- == 0UL)
        {
            TIM3->CR1 = 0UL;
            return fail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
    }
    TIM3->CR1 = 0UL;
    return 1U;
}

static uint8_t live_config(uint32_t enable, uint32_t output, uint8_t reference)
{
    uint32_t ref = reference == 0U ? 0UL :
                   ((uint32_t)(reference - 1U) << VREFBUF_CR_VREFBUFSEL_Pos) | VREFBUF_CR_VREFBUFEN;
    return ((dac_at()->CR & DAC_TEST_CR_MASK) == enable &&
            (dac_at()->OC & DAC_TEST_OC_MASK) == output &&
            (dac_at()->CLKCR & DAC_TEST_CLK_MASK) == DAC_TEST_CLK_VALUE &&
            analog_ready(GPIOC, 0U) != 0U && analog_ready(GPIOC, 1U) != 0U &&
            (reference == 0U || (analog_ready(GPIOA, 0U) != 0U &&
             (VREFBUF->CR & (VREFBUF_CR_VREFBUFSEL | VREFBUF_CR_VREFBUFEN)) == ref))) ? 1U : 0U;
}

uint8_t ATE430_DacOutputActive(void)
{
    return dac_output_active;
}

uint8_t ATE430_DacRun(void)
{
    uint8_t initialized = 0U;
    uint8_t configured = 0U;
    uint8_t previous_channel = 0U;
    uint8_t previous_buffer = 0U;
    uint8_t previous_reference = 0U;
    uint32_t saved_trim = 0UL;
    DAC12_TypeDef *dac = dac_at();
    for (;;)
    {
        uint8_t channel = ATE_ReceiveByte();
        uint8_t buffer = ATE_ReceiveByte();
        uint8_t reference = ATE_ReceiveByte();
        uint8_t high = ATE_ReceiveByte();
        uint8_t low = ATE_ReceiveByte();
        uint32_t code = ((uint32_t)high << 8) | low;
        uint32_t enable = channel == 1U ? DAC_CR_EN1 : DAC_CR_EN2;
        uint32_t output = buffer == 0U ? DAC_OC_DAC_EXTEN_1 : DAC_OC_DAC_EXTEN_0;
        uint32_t gpio_clocks = RCC_AHBENR2_GPIOCEN;
        uint32_t peripheral_clocks = RCC_APBENR4_DAC12EN;
        uint8_t same;
        /* 五字段未收全时，旧输出和OUTPUT_READY保持；完整校验后才改硬件。 */
        ATE430_DiagMark(ATE_DIAG_TEST_DAC, channel, ATE_DIAG_STAGE_PARAMETERS);
        if ((channel != 1U && channel != 2U) || buffer > 1U || reference > 5U || high > 15U)
        {
            return fail(ATE_DIAG_ERROR_PARAMETER);
        }
        if (pin_allowed(2U, 0U) == 0U || pin_allowed(2U, 1U) == 0U ||
            (reference != 0U && pin_allowed(0U, 0U) == 0U))
        {
            return fail(ATE_DIAG_ERROR_RESOURCE);
        }
        if (initialized == 0U)
        {
            if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE) { return fail(ATE_DIAG_ERROR_CLOCK_TIMEOUT); }
            initialized = 1U;
        }
        if (channel == 2U) { output |= DAC_OC_DAC_EXTSRC_CR; }
        if (reference != 0U)
        {
            output |= DAC_OC_DAC_VREFSEL;
            gpio_clocks |= RCC_AHBENR2_GPIOAEN;
            peripheral_clocks |= RCC_APBENR4_VREFBUFEN;
        }
        same = (configured != 0U && channel == previous_channel && buffer == previous_buffer &&
                reference == previous_reference) ? 1U : 0U;
        ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
        if (same != 0U)
        {
            /* 同配置只写码值；数字配置异常锁存首错，不自动重启掩盖故障。 */
            if ((RCC->AHBENR2 & gpio_clocks) != gpio_clocks ||
                (RCC->APBENR4 & peripheral_clocks) != peripheral_clocks ||
                live_config(enable, output, reference) == 0U)
            {
                return fail(ATE_DIAG_ERROR_MISMATCH);
            }
        }
        else
        {
            RCC->AHBENR2 |= gpio_clocks;
            RCC->APBENR4 |= peripheral_clocks;
            if ((RCC->AHBENR2 & gpio_clocks) != gpio_clocks ||
                (RCC->APBENR4 & peripheral_clocks) != peripheral_clocks)
            {
                return fail(ATE_DIAG_ERROR_MISMATCH);
            }
            if ((dac->OC & DAC_OC_DAC_CALMODE) != 0UL)
            {
                return fail(ATE_DIAG_ERROR_RESOURCE);
            }
            if (configured == 0U) { saved_trim = dac->OC & DAC_OC_DAC_OS_TRIMCR; }
            dac_session_owned = 1U;
            dac_output_active = 0U;
            dac->OC &= ~DAC_OC_DAC_EXTEN;
            dac->CR &= ~DAC_TEST_CR_MASK;
            if ((dac->OC & DAC_OC_DAC_EXTEN) != 0UL || (dac->CR & DAC_TEST_CR_MASK) != 0UL)
            {
                return fail(ATE_DIAG_ERROR_MISMATCH);
            }
            analog_pin(GPIOC, 0U);
            analog_pin(GPIOC, 1U);
            if (reference != 0U)
            {
                uint32_t ref = ((uint32_t)(reference - 1U) << VREFBUF_CR_VREFBUFSEL_Pos) | VREFBUF_CR_VREFBUFEN;
                analog_pin(GPIOA, 0U); /* RM17.1：PA0/VREFBUF；不得抢占当前触发脚。 */
                if (configured == 0U || reference != previous_reference ||
                    (VREFBUF->CR & 15UL) != ref)
                {
                    VREFBUF->CR &= ~VREFBUF_CR_VREFBUFEN;
                    MODIFY_REG(VREFBUF->CR, 15UL, ref);
                    if ((VREFBUF->CR & 15UL) != ref) { return fail(ATE_DIAG_ERROR_MISMATCH); }
                    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
                    if (wait_us(DAC_VREF_START_US) == 0U) { return 0U; }
                }
            }
            else if (configured != 0U && previous_reference != 0U)
            {
                VREFBUF->CR &= ~VREFBUF_CR_VREFBUFEN;
                if ((VREFBUF->CR & VREFBUF_CR_VREFBUFEN) != 0UL) { return fail(ATE_DIAG_ERROR_MISMATCH); }
            }
            MODIFY_REG(dac->CLKCR, DAC_TEST_CLK_MASK, DAC_TEST_CLK_VALUE);
            MODIFY_REG(dac->OC, DAC_TEST_OC_MASK, output);
            MODIFY_REG(dac->CR, DAC_TEST_CR_MASK, enable);
            if (live_config(enable, output, reference) == 0U) { return fail(ATE_DIAG_ERROR_MISMATCH); }
            ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
            if (wait_us(DAC_WAKE_US) == 0U) { return 0U; }
        }
        ATE430_DiagStage(ATE_DIAG_STAGE_OPERATION);
        if (channel == 1U) { dac->DHR12R1 = code; }
        else { dac->DHR12R2 = code; }
        /* TEN=0，PCLK1=8MHz自动更新DOR；数字窗口后再计模拟建立时间。 */
        if (wait_us(DAC_DIGITAL_US) == 0U || wait_us(buffer != 0U ? 6UL : 3UL) == 0U) { return 0U; }
        if (((channel == 1U ? dac->DOR1 : dac->DOR2) & 0xFFFUL) != code ||
            live_config(enable, output, reference) == 0U ||
            (dac->OC & DAC_OC_DAC_OS_TRIMCR) != saved_trim)
        {
            return fail(ATE_DIAG_ERROR_MISMATCH);
        }
        previous_channel = channel;
        previous_buffer = buffer;
        previous_reference = reference;
        configured = 1U;
        dac_output_active = 1U;
        ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
        /* 就绪仅是数字配置与等待完成。ATE测真实电压，不发布HH、不写OTP/Flash。 */
    }
}
