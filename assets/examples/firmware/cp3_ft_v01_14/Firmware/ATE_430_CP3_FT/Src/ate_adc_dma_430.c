#include "ate_adc_dma_430.h"
#include "ate_stage430.h"
#include "ate_cp1_430.h"
#include <stddef.h>

#define ADC_POLL_LIMIT 100000UL
#define ADC_CLEAR_FLAGS 0x81FUL
#define DMA_HALFWORD_FIXED_TO_INCREMENT (DMA_CCR_MINC_0 | DMA_CCR_PSIZE_0 | DMA_CCR_MSIZE_0)

volatile ATE430_AdcResult g_ate430_adc_result
    __attribute__((section(".bss.ate_adc_result_430"), aligned(4), used));
typedef char adc_header_must_be_64[(offsetof(ATE430_AdcResult, samples) == 64U) ? 1 : -1];
typedef char adc_result_must_be_96[(sizeof(ATE430_AdcResult) == 96U) ? 1 : -1];
typedef char dac_register_offsets_match[(offsetof(DAC12_TypeDef, OC) == 0x38U &&
    offsetof(DAC34_TypeDef, OC) == 0x38U && offsetof(DAC34_TypeDef, DHR8R2) == 0x14U) ? 1 : -1];

static const uint8_t adc1_pads[8] = {0x35U, 0x34U, 0x33U, 0x32U, 0x23U, 0x22U, 0x37U, 0x38U};
static const uint8_t adc2_pads[5] = {0x31U, 0x30U, 0x2FU, 0x2EU, 0x39U};
static const uint8_t adc3_pads[14] = {0x2BU, 0x2AU, 0x29U, 0x28U, 0x2DU, 0x2CU, 0x27U,
                                   0x26U, 0x25U, 0x24U, 0x21U, 0x20U, 0x1FU, 0x1EU};
static const uint8_t opa_input_pads[4] = {0x10U, 0x15U, 0x21U, 0x2BU};

enum
{
    SOURCE_EXTERNAL = 0, SOURCE_OPA, SOURCE_DAC, SOURCE_VREFINT,
    SOURCE_BUFFER, SOURCE_VREFBUF, SOURCE_TS, SOURCE_VCC3, SOURCE_UNSUPPORTED
};

void ATE430_AdcInvalidate(void)
{
    uint32_t i;
    volatile uint32_t *header = &g_ate430_adc_result.magic;
    g_ate430_adc_result.state = ATE430_ADC_EMPTY;
    __DSB();
    for (i = 0UL; i < 16UL; i++)
    {
        header[i] = 0UL;
    }
    g_ate430_adc_result.magic = ATE430_ADC_MAGIC;
    g_ate430_adc_result.version = 0x0001000BUL;
    g_ate430_adc_result.resolution = 14UL;
    g_ate430_adc_result.data_address = ATE430_ADC_DATA_ADDRESS;
    g_ate430_adc_result.sample_bytes = 2UL;
    g_ate430_adc_result.adc_clock_hz = 0UL; /* 尚未选择本次通道时不声明时钟条件。 */
    g_ate430_adc_result.flags = 1UL; /* bit0=raw16；不再置旧8MHz联调标志bit1。 */
    __DSB();
}

static uint8_t wait_reg(volatile const uint32_t *reg, uint32_t mask, uint32_t expected)
{
    uint32_t polls = ADC_POLL_LIMIT;
    while ((*reg & mask) != expected)
    {
        if (polls-- == 0UL)
        {
            return 0U;
        }
    }
    return 1U;
}

static uint8_t stop_adc(ADC_TypeDef *adc)
{
    DMA1_Channel1->CCR &= ~DMA_CCR_EN;
    __DSB();
    if ((adc->CR & ADC_CR_ADSTART) != 0UL)
    {
        adc->CR |= ADC_CR_ADSTP;
        if (wait_reg(&adc->CR, ADC_CR_ADSTART | ADC_CR_ADSTP, 0UL) == 0U)
        {
            return 0U;
        }
    }
    if ((adc->CR & ADC_CR_ADEN) != 0UL)
    {
        adc->CR |= ADC_CR_ADDIS;
        if (wait_reg(&adc->CR, ADC_CR_ADEN | ADC_CR_ADDIS, 0UL) == 0U)
        {
            return 0U;
        }
    }
    return 1U;
}

static uint8_t fail(ADC_TypeDef *adc, uint8_t error)
{
    ATE430_DiagFail(error);
    if (adc != NULL)
    {
        (void)stop_adc(adc);
    }
    g_ate430_adc_result.error = ATE430_DiagRead() & 0xFFUL;
    g_ate430_adc_result.completed = 0UL;
    __DSB();
    g_ate430_adc_result.state = ATE430_ADC_ERROR;
    __DSB();
    return 0U;
}

static uint8_t pin_allowed(uint8_t encoded)
{
    uint8_t port = encoded >> 4U;
    uint8_t pin = encoded & 15U;
    return (ATE430_StagePinAllowed(port, pin) != 0U &&
            (g_ate_diag.selected_masks[port] & (1UL << pin)) != 0UL) ? 1U : 0U;
}

static void analog_pin(uint8_t encoded)
{
    uint32_t port = encoded >> 4U;
    uint32_t shift = (encoded & 15U) * 2UL;
    GPIO_TypeDef *gpio = (GPIO_TypeDef *)(GPIOA_BASE + port * 0x400UL);
    RCC->AHBENR2 |= 1UL << port;
    (void)RCC->AHBENR2;
    gpio->PUPDR &= ~(3UL << shift);
    gpio->MODER |= 3UL << shift;
}

static uint8_t select_source(uint8_t instance, uint8_t channel, uint8_t external_count)
{
    if (channel < 4U) { return SOURCE_OPA; }
    if (channel < (uint8_t)(4U + external_count)) { return SOURCE_EXTERNAL; }
    if (instance == 1U && channel == 12U) { return SOURCE_VREFINT; }
    if ((instance == 1U && channel == 13U) || (instance == 3U && channel == 18U))
    {
        return SOURCE_BUFFER;
    }
    if ((instance == 1U && channel == 14U) || (instance == 3U && channel == 19U))
    {
        return SOURCE_VCC3;
    }
    if (instance == 2U)
    {
        if (channel >= 9U && channel <= 12U) { return SOURCE_DAC; }
        if (channel == 13U) { return SOURCE_VREFBUF; }
        if (channel == 14U) { return SOURCE_TS; }
    }
    return SOURCE_UNSUPPORTED;
}

static uint8_t settle_source(uint32_t microseconds)
{
    uint16_t start;
    uint32_t polls = ADC_POLL_LIMIT;
    ATE430_StageTimerStart();
    start = (uint16_t)TIM3->CNT;
    while ((uint16_t)((uint16_t)TIM3->CNT - start) < microseconds)
    {
        if (polls-- == 0UL)
        {
            TIM3->CR1 = 0UL;
            return 0U;
        }
    }
    TIM3->CR1 = 0UL;
    return 1U;
}

static uint8_t prepare_source(uint8_t source, uint8_t channel)
{
    uint32_t delay_us = 50UL;
    uint32_t expected;
    if (source == SOURCE_OPA)
    {
        volatile uint32_t *csr = (volatile uint32_t *)(OPA_BASE + (uint32_t)channel * 4UL);
        RCC->APBENR4 |= RCC_APBENR4_OPAEN;
        (void)RCC->APBENR4;
        *csr = 0UL;
        /* 新表PGA1..4目标1.65V：ATE在对应VINP0施加1.65V。
         * MODE10跟随、INTOEN=1、EN=1；不打开外部输出，不操作其他OPA实例。 */
        *csr = 0x8101UL;
        if ((*csr & 0xC301UL) != 0x8101UL) { return 0U; }
    }
    else if (source == SOURCE_DAC)
    {
        uint8_t index = channel - 9U;
        uint32_t enable = (index & 1U) == 0U ? DAC_CR_EN1 : DAC_CR_EN2;
        RCC->APBENR4 |= index < 2U ? RCC_APBENR4_DAC12EN : RCC_APBENR4_DAC34EN;
        (void)RCC->APBENR4;
        /* CH9/10=DAC1_CH1/CH2，CH11/12=DAC2_CH1/CH2。
         * 数据手册2.13及设备结构：DAC12为12bit、DAC34为8bit，不能共用12bit码。
         * VCC=3.3V时，按新表四路目标电压四舍五入量化；ADC限值仍由ATE决定。 */
        if (index < 2U)
        {
            DAC12_TypeDef *dac = (DAC12_TypeDef *)DAC12_BASE;
            uint32_t internal = index == 0U ? DAC_OC_DAC_INTER1_CR : DAC_OC_DAC_INTER2_CR;
            dac->CR = 0UL;
            /* 保留OS_TRIM，VREF=VCC，仅开所选内部通道；TEN=0自动更新DOR。 */
            MODIFY_REG(dac->OC, DAC_OC_DAC_EXTEN | DAC_OC_DAC_EXTSRC_CR | DAC_OC_DAC_VREFSEL |
                       DAC_OC_DAC_INTER1_CR | DAC_OC_DAC_INTER2_CR | DAC_OC_DAC_CALMODE |
                       DAC_OC_DAC_EXTCH_CR, internal);
            if (index == 0U) { dac->DHR12R1 = 1489UL; }
            else { dac->DHR12R2 = 1365UL; }
            dac->CR = enable;
            if ((dac->CR & (DAC_CR_EN1 | DAC_CR_EN2 | DAC_CR_TEN1 | DAC_CR_TEN2)) != enable ||
                (dac->OC & (DAC_OC_DAC_INTER1_CR | DAC_OC_DAC_INTER2_CR | DAC_OC_DAC_EXTEN |
                            DAC_OC_DAC_VREFSEL | DAC_OC_DAC_CALMODE)) != internal)
            {
                return 0U;
            }
        }
        else
        {
            DAC34_TypeDef *dac = (DAC34_TypeDef *)DAC34_BASE;
            dac->CR = 0UL;
            /* DAC34的OC只有VREFSEL，内部通路直接连接，不能写DAC12的INTER/EXTEN位。 */
            dac->OC &= ~DAC_OC_DAC_VREFSEL;
            if (index == 2U) { dac->DHR8R1 = 128UL; }
            else { dac->DHR8R2 = 159UL; }
            dac->CR = enable;
            if ((dac->CR & (DAC_CR_EN1 | DAC_CR_EN2)) != enable ||
                (dac->OC & DAC_OC_DAC_VREFSEL) != 0UL)
            {
                return 0U;
            }
        }
    }
    else if (source == SOURCE_VREFBUF)
    {
        RCC->APBENR4 |= RCC_APBENR4_VREFBUFEN;
        (void)RCC->APBENR4;
        MODIFY_REG(VREFBUF->CR, VREFBUF_CR_VREFBUFSEL | VREFBUF_CR_VREFBUFEN, VREFBUF_CR_VREFBUFEN);
        if ((VREFBUF->CR & (VREFBUF_CR_VREFBUFSEL | VREFBUF_CR_VREFBUFEN)) != VREFBUF_CR_VREFBUFEN)
        {
            return 0U;
        }
    }
    else if (source != SOURCE_VCC3)
    {
        expected = source == SOURCE_TS ? ADC_CCR_VSENSESEL : ADC_CCR_VREFEN;
        if (source == SOURCE_BUFFER)
        {
            expected |= ADC_CCR_BUFFER_EN | ADC_CCR_BUFFER_SEL_CR;
        }
        /* 公共模拟源通过ADC12_COMMON控制；ADC3仍用自己的CCR时钟字段。
         * BUFFER bit26保持0，正常Buffer路径不依赖旁路/校准名称争议。 */
        MODIFY_REG(ADC12_COMMON->CCR, ADC_CCR_VREFEN | ADC_CCR_VSENSESEL |
                   ADC_CCR_BUFFER_EN | ADC_CCR_BUFFER_SEL_CR | ADC_CCR_BUFFER_CAL_CR, expected);
        if ((ADC12_COMMON->CCR & (ADC_CCR_VREFEN | ADC_CCR_VSENSESEL |
             ADC_CCR_BUFFER_EN | ADC_CCR_BUFFER_SEL_CR | ADC_CCR_BUFFER_CAL_CR)) != expected)
        {
            return 0U;
        }
        /* 430 LL给TS稳定120us、VREFINT12us。其余50us是本候选模拟源调试裕量。 */
        if (source == SOURCE_TS) { delay_us = 120UL; }
    }
    __DSB();
    return settle_source(delay_us);
}

static void ranks(ADC_TypeDef *adc, uint8_t channel, uint8_t count)
{
    uint32_t sequence[4] = {0UL, 0UL, 0UL, 0UL};
    uint32_t rank;
    sequence[0] = (uint32_t)count - 1UL;
    /* 重复同一通道组成有限规则序列。转换次数由SQR.L严格限定，不用CONT；
     * DMA搬完即自然EOS，避免CPU停连续转换的延迟额外制造OVR。 */
    for (rank = 0UL; rank < (uint32_t)count; rank++)
    {
        if (rank < 4UL)
        {
            sequence[0] |= (uint32_t)channel << (6UL * (rank + 1UL));
        }
        else
        {
            uint32_t index = 1UL + (rank - 4UL) / 5UL;
            sequence[index] |= (uint32_t)channel << (6UL * ((rank - 4UL) % 5UL));
        }
    }
    adc->SQR1 = sequence[0];
    adc->SQR2 = sequence[1];
    adc->SQR3 = sequence[2];
    adc->SQR4 = sequence[3];
}

uint8_t ATE430_AdcDmaRun(void)
{
    uint8_t mode;
    uint8_t instance;
    uint8_t channel;
    uint8_t high;
    uint8_t low;
    uint16_t count;
    uint8_t pad;
    const uint8_t *pins;
    uint8_t channels;
    uint8_t source;
    uint32_t polls;
    uint32_t flags;
    ADC_TypeDef *adc;

    ATE430_AdcInvalidate();
    mode = ATE_ReceiveByte();
    instance = ATE_ReceiveByte();
    channel = ATE_ReceiveByte();
    high = ATE_ReceiveByte();
    low = ATE_ReceiveByte();
    count = (uint16_t)(((uint16_t)high << 8U) | low);
    ATE430_DiagMark(ATE_DIAG_TEST_ADC, (uint8_t)((mode << 4U) | instance), ATE_DIAG_STAGE_PARAMETERS);
    g_ate430_adc_result.mode = mode;
    g_ate430_adc_result.adc = instance;
    g_ate430_adc_result.channel = channel;
    g_ate430_adc_result.requested = count;
    g_ate430_adc_result.data_bytes = (uint32_t)count * 2UL;
    g_ate430_adc_result.state = ATE430_ADC_BUSY;
    if (count == 0U || count > ATE430_ADC_MAX_SAMPLES || instance < 1U || instance > 3U)
    {
        return fail(NULL, ATE_DIAG_ERROR_PARAMETER);
    }
    if (mode == 4U)
    {
        /* 新表ADC1/3同步机制尚未对齐，不能用旧ADC1/2或两次独立采样冒充。 */
        return fail(NULL, ATE_DIAG_ERROR_ENTRY);
    }
    if (mode != 2U && mode != 3U)
    {
        return fail(NULL, ATE_DIAG_ERROR_PARAMETER);
    }
    pins = instance == 1U ? adc1_pads : (instance == 2U ? adc2_pads : adc3_pads);
    channels = instance == 1U ? 8U : (instance == 2U ? 5U : 14U);
    source = select_source(instance, channel, channels);
    if (source == SOURCE_UNSUPPORTED)
    {
        return fail(NULL, ATE_DIAG_ERROR_RESOURCE);
    }
    if (mode == 3U && channel != 4U)
    {
        return fail(NULL, ATE_DIAG_ERROR_RESOURCE);
    }
    pad = source == SOURCE_EXTERNAL ? pins[channel - 4U] :
          (source == SOURCE_OPA ? opa_input_pads[channel] : 0xFFU);
    if ((pad != 0xFFU && pin_allowed(pad) == 0U) || (mode == 3U && pin_allowed(pins[1]) == 0U))
    {
        return fail(NULL, ATE_DIAG_ERROR_RESOURCE);
    }
    if ((source == SOURCE_EXTERNAL && ATE430_AdcClock64() == 0U) ||
        (source != SOURCE_EXTERNAL && ATE_PlatformSetClock(2U) != ATE_ERROR_NONE))
    {
        return fail(NULL, ATE_DIAG_ERROR_CLOCK_TIMEOUT);
    }
    g_ate430_adc_result.adc_clock_hz = source == SOURCE_EXTERNAL ? 64000000UL : 16000000UL;
    g_ate430_adc_result.sample_time_code = source == SOURCE_EXTERNAL ? 0UL : 6UL;
    g_ate430_adc_result.flags = source == SOURCE_EXTERNAL ? 1UL : 5UL; /* bit2=内部源；bit0=raw16。 */
    TIM2->CR1 = 0UL;
    NVIC_DisableIRQ(TIM2_IRQn);
    NVIC_DisableIRQ(DMA1_Channel1_IRQn);
    RCC->AHBENR1 |= RCC_AHBENR1_DMA1EN;
    RCC->APBENR4 |= RCC_APBENR4_SYSCFGEN | RCC_APBENR4_ADC1EN | RCC_APBENR4_ADC2EN | RCC_APBENR4_ADC3EN;
    DMA1_Channel1->CCR = 0UL;
    DMA1->IFCR = 0xFUL;
    RCC->APBRSTR4 |= RCC_APBRSTR4_ADC1RST | RCC_APBRSTR4_ADC2RST | RCC_APBRSTR4_ADC3RST;
    RCC->APBRSTR4 &= ~(RCC_APBRSTR4_ADC1RST | RCC_APBRSTR4_ADC2RST | RCC_APBRSTR4_ADC3RST);
    /* 外部：异步PLL64 /1。内部：PCLK16 /1。两组时钟域均显式配置并读回。 */
    {
        uint32_t route = RCC_CCIPR2_ADC1KEN | RCC_CCIPR2_ADC2KEN | RCC_CCIPR2_ADC3KEN;
        uint32_t clock_mode = source == SOURCE_EXTERNAL ? 0UL : 3UL << ADC_CCR_CKMODE_Pos;
        if (source == SOURCE_EXTERNAL)
        {
            route |= (1UL << RCC_CCIPR2_ADC12SEL_Pos) | (1UL << RCC_CCIPR2_ADC3SEL_Pos);
        }
        MODIFY_REG(RCC->CCIPR2, RCC_CCIPR2_ADC12SEL | RCC_CCIPR2_ADC3SEL, route);
        ADC12_COMMON->CCR = clock_mode;
        ADC3->CCR = clock_mode;
        if ((RCC->CCIPR2 & (RCC_CCIPR2_ADC12SEL | RCC_CCIPR2_ADC3SEL |
             RCC_CCIPR2_ADC1KEN | RCC_CCIPR2_ADC2KEN | RCC_CCIPR2_ADC3KEN)) != route ||
            (ADC12_COMMON->CCR & (ADC_CCR_CKMODE | ADC_CCR_PRESC)) != clock_mode ||
            (ADC3->CCR & (ADC_CCR_CKMODE | ADC_CCR_PRESC)) != clock_mode)
        {
            return fail(NULL, ATE_DIAG_ERROR_MISMATCH);
        }
    }
    if (source == SOURCE_EXTERNAL &&
        (SystemCoreClock != 64000000UL || (RCC->CR & RCC_CR_PLLRDY) == 0UL ||
         (RCC->CFGR1 & RCC_CFGR1_SWS) != RCC_CFGR1_SWS_PLL))
    {
        return fail(NULL, ATE_DIAG_ERROR_MISMATCH);
    }
    if (pad != 0xFFU) { analog_pin(pad); }
    if (mode == 3U)
    {
        analog_pin(pins[1]);
    }
    adc = instance == 1U ? ADC1 : (instance == 2U ? ADC2 : ADC3);
    ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
    adc->CFGR = ADC_CFGR_DMAEN; /* RES00=14bit，右对齐，有限规则序列，无CONT/循环DMA。 */
    adc->CFGR2 = 0UL;
    adc->DIFSEL = mode == 3U ? 1UL << channel : 0UL;
    adc->SMPR1 = 0UL;
    adc->SMPR2 = 0UL;
    /* 2026-11-03用户确认实际die允许ANACR bit5=VCC3_EN，覆盖旧表reserved描述。 */
    adc->ANACR = source == SOURCE_VCC3 ? ADC_ANACR_VCC3_EN : 0UL;
    if (source != SOURCE_EXTERNAL)
    {
        if ((adc->ANACR & ADC_ANACR_VCC3_EN) !=
            (source == SOURCE_VCC3 ? ADC_ANACR_VCC3_EN : 0UL))
        {
            return fail(adc, ATE_DIAG_ERROR_MISMATCH);
        }
        if (channel < 10U) { adc->SMPR1 = 6UL << ((uint32_t)channel * 3UL); }
        else { adc->SMPR2 = 6UL << ((uint32_t)(channel - 10U) * 3UL); }
        if ((channel < 10U ? adc->SMPR1 : adc->SMPR2) !=
            (6UL << ((uint32_t)(channel < 10U ? channel : channel - 10U) * 3UL)))
        {
            return fail(adc, ATE_DIAG_ERROR_MISMATCH);
        }
        if (prepare_source(source, channel) == 0U)
        {
            return fail(adc, ATE_DIAG_ERROR_SYNC_TIMEOUT);
        }
    }
    ranks(adc, channel, (uint8_t)count);
    adc->ISR = ADC_CLEAR_FLAGS;
    adc->CR = ADC_CR_ADCAL;
    ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
    if (wait_reg(&adc->ISR, ADC_ISR_EOCAL, ADC_ISR_EOCAL) == 0U ||
        wait_reg(&adc->CR, ADC_CR_ADCAL, 0UL) == 0U)
    {
        return fail(adc, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    }
    adc->ISR = ADC_CLEAR_FLAGS;
    adc->CR = ADC_CR_ADEN;
    if (wait_reg(&adc->ISR, ADC_ISR_ADRDY, ADC_ISR_ADRDY) == 0U)
    {
        return fail(adc, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    }
    MODIFY_REG(SYSCFG->CFGR[2], 0x7FUL, (uint32_t)instance - 1UL);
    DMA1_Channel1->CNDTR = count;
    DMA1_Channel1->CPAR = (uint32_t)&adc->DR; /* CPU只给DMA源地址，绝不直接读DR。 */
    DMA1_Channel1->CMAR = ATE430_ADC_DATA_ADDRESS;
    DMA1_Channel1->CNBTR = 0UL;
    DMA1->IFCR = 0xFUL;
    DMA1_Channel1->CCR = DMA_HALFWORD_FIXED_TO_INCREMENT | DMA_CCR_EN;
    __DSB();
    ATE430_DiagStage(ATE_DIAG_STAGE_OPERATION);
    adc->CR |= ADC_CR_ADSTART;
    polls = ADC_POLL_LIMIT;
    for (;;)
    {
        flags = DMA1->ISR;
        if ((flags & DMA_ISR_TEIF1) != 0UL)
        {
            return fail(adc, ATE_DIAG_ERROR_HARDWARE);
        }
        if ((adc->ISR & ADC_ISR_OVR) != 0UL)
        {
            return fail(adc, ATE_DIAG_ERROR_LOST_SAMPLE);
        }
        if ((flags & DMA_ISR_TCIF1) != 0UL)
        {
            break;
        }
        if (polls-- == 0UL)
        {
            return fail(adc, ATE_DIAG_ERROR_TIMEOUT);
        }
    }
    DMA1_Channel1->CCR &= ~DMA_CCR_EN;
    __DSB();
    if (DMA1_Channel1->CNDTR != 0UL || (adc->ISR & (ADC_ISR_EOS | ADC_ISR_OVR)) != ADC_ISR_EOS)
    {
        return fail(adc, ATE_DIAG_ERROR_LOST_SAMPLE);
    }
    if (stop_adc(adc) == 0U)
    {
        return fail(adc, ATE_DIAG_ERROR_SYNC_TIMEOUT);
    }
    /* 无ADC精度判限、无去极值/平均。DMA已停，数据只供ATE读取。 */
    g_ate430_adc_result.completed = count;
    ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
    __DSB();
    g_ate430_adc_result.state = ATE430_ADC_READY; /* 最后提交，防止旧/半包数据假就绪。 */
    __DSB();
    return 1U;
}
