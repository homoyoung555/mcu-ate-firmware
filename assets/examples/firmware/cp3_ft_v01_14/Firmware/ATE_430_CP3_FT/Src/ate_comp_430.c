#include "ate_stage430.h"
#include "ate_comp_430.h"

/* 寄存器表COMP R2..19：RO OUT/保留位不参与配置比较，LOCK先单独拒绝。
 * WINMODE只在奇数CSR有效；显式使用真实[14:11]，不沿旧头的错误注释。 */
#define COMP_ODD_CONFIG  0x200DFF19UL
#define COMP_EVEN_CONFIG 0x2005FF19UL
#define COMP_FILTER_CONFIG 0xFFFF0001UL
#define COMP_SETTLE_US 5UL /* 430数据手册表5-33，高速tSTART最大5us。 */

typedef struct { uint8_t instance; uint8_t pin; uint8_t af; } CompRoute;
static const uint8_t positive[6][3] =
{
    {0x35U,0x2BU,0x27U}, {0x34U,0x2AU,0x26U}, {0x33U,0x29U,0x24U},
    {0x31U,0x28U,0x21U}, {0x30U,0x2DU,0x25U}, {0x2FU,0x2CU,0x20U}
};
static const uint8_t negative[6] = {0x0FU,0x10U,0x11U,0x12U,0x13U,0x14U};
/* 当前IOMUX逐实例26条合法OUT；使用硬件AF，CPU不复制COMP_OUT到GPIO。 */
static const CompRoute routes[] =
{
    {1U,0x1BU,9U},{1U,0x26U,12U},{1U,0x38U,12U},{1U,0x3FU,8U},{1U,0x58U,7U},
    {2U,0x1CU,9U},{2U,0x27U,12U},{2U,0x37U,12U},{2U,0x56U,8U},{2U,0x58U,8U},
    {3U,0x1DU,9U},{3U,0x28U,12U},{3U,0x36U,12U},{3U,0x58U,9U},
    {4U,0x19U,9U},{4U,0x29U,12U},{4U,0x39U,9U},{4U,0x58U,11U},
    {5U,0x1FU,9U},{5U,0x2AU,12U},{5U,0x38U,9U},{5U,0x58U,12U},
    {6U,0x1EU,9U},{6U,0x2BU,12U},{6U,0x37U,9U},{6U,0x58U,13U}
};
static uint8_t active_output = 0xFFU;
static uint8_t output_active;

static COMP_TypeDef *comp_at(uint8_t index)
{
    return (COMP_TypeDef *)(COMP1_BASE + (uint32_t)index * 16UL);
}

static uint32_t config_mask(uint8_t index)
{
    return (index & 1U) == 0U ? COMP_ODD_CONFIG : COMP_EVEN_CONFIG;
}

static GPIO_TypeDef *gpio_at(uint8_t encoded)
{
    return (GPIO_TypeDef *)(GPIOA_BASE + (uint32_t)(encoded >> 4U) * 0x400UL);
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
    GPIO_TypeDef *gpio = gpio_at(encoded);
    uint32_t shift = (encoded & 15U) * 2UL;
    MODIFY_REG(gpio->PUPDR, 3UL << shift, 0UL);
    MODIFY_REG(gpio->MODER, 3UL << shift, 3UL << shift);
}

static uint8_t analog_ready(uint8_t encoded)
{
    GPIO_TypeDef *gpio = gpio_at(encoded);
    uint32_t mask = 3UL << ((encoded & 15U) * 2UL);
    return ((gpio->MODER & mask) == mask && (gpio->PUPDR & mask) == 0UL) ? 1U : 0U;
}

static void release_output(void)
{
    output_active = 0U;
    if (active_output != 0xFFU)
    {
        analog_pin(active_output);
        active_output = 0xFFU;
    }
}

static uint8_t fail(uint8_t error)
{
    uint8_t index;
    ATE430_DiagFail(error);
    /* 错帧不能留下上一档硬件OUT冒充本次配置；LOCK不写、未开门控不碰寄存器。 */
    if ((RCC->APBENR4 & RCC_APBENR4_COMPEN) != 0UL)
    {
        for (index = 0U; index < 6U; index++)
        {
            comp_at(index)->CSR &= ~COMP_CSR_EN;
        }
    }
    release_output();
    return 0U;
}

static uint8_t settle(void)
{
    uint16_t start = (uint16_t)TIM3->CNT;
    uint32_t polls = 10000UL;
    while ((uint16_t)((uint16_t)TIM3->CNT - start) < COMP_SETTLE_US)
    {
        if (polls-- == 0UL) { return fail(ATE_DIAG_ERROR_SYNC_TIMEOUT); }
    }
    return 1U;
}

uint8_t ATE430_CompOutputActive(void)
{
    return output_active;
}

uint8_t ATE430_CompRun(void)
{
    uint8_t initialized = 0U;
    for (;;)
    {
        uint8_t instance = ATE_ReceiveByte();
        uint8_t inp = ATE_ReceiveByte();
        uint8_t inm = ATE_ReceiveByte();
        uint8_t out = ATE_ReceiveByte();
        uint8_t channel;
        uint8_t af = 0xFFU;
        uint8_t index;
        uint32_t shift;
        uint32_t expected;
        GPIO_TypeDef *gpio;
        COMP_TypeDef *comp;
        /* 下一完整四字段收到前，旧输出保持。未收全不改有效硬件配置。 */
        ATE430_DiagMark(ATE_DIAG_TEST_COMP, instance, ATE_DIAG_STAGE_PARAMETERS);
        if (instance < 1U || instance > 6U) { return fail(ATE_DIAG_ERROR_PARAMETER); }
        if (pin_allowed(inp) == 0U || pin_allowed(inm) == 0U || pin_allowed(out) == 0U ||
            inp == inm || inp == out || inm == out)
        {
            return fail(ATE_DIAG_ERROR_RESOURCE);
        }
        for (channel = 0U; channel < 3U; channel++)
        {
            if (positive[instance - 1U][channel] == inp) { break; }
        }
        for (index = 0U; index < sizeof(routes) / sizeof(routes[0]); index++)
        {
            if (routes[index].instance == instance && routes[index].pin == out)
            {
                af = routes[index].af;
                break;
            }
        }
        if (channel == 3U || inm != negative[instance - 1U] || af == 0xFFU)
        {
            return fail(ATE_DIAG_ERROR_RESOURCE);
        }
        if (initialized == 0U)
        {
            if (ATE_PlatformSetClock(1U) != ATE_ERROR_NONE)
            {
                return fail(ATE_DIAG_ERROR_CLOCK_TIMEOUT);
            }
            initialized = 1U;
        }
        ATE430_DiagStage(ATE_DIAG_STAGE_CONFIG);
        RCC->APBENR4 |= RCC_APBENR4_COMPEN;
        RCC->AHBENR2 |= (1UL << (inp >> 4U)) | (1UL << (inm >> 4U)) | (1UL << (out >> 4U));
        if ((RCC->APBENR4 & RCC_APBENR4_COMPEN) == 0UL ||
            (RCC->AHBENR2 & ((1UL << (inp >> 4U)) | (1UL << (inm >> 4U)) | (1UL << (out >> 4U)))) !=
            ((1UL << (inp >> 4U)) | (1UL << (inm >> 4U)) | (1UL << (out >> 4U))))
        {
            return fail(ATE_DIAG_ERROR_MISMATCH);
        }
        /* 先检查所有LOCK，不能写锁定位或通过复位隐藏冲突。 */
        for (index = 0U; index < 6U; index++)
        {
            if ((comp_at(index)->CSR & COMP_CSR_LOCK) != 0UL)
            {
                return fail(ATE_DIAG_ERROR_RESOURCE);
            }
        }
        output_active = 0U;
        for (index = 0U; index < 6U; index++)
        {
            comp = comp_at(index);
            comp->CSR &= ~config_mask(index);
            comp->FR &= ~COMP_FILTER_CONFIG;
            if ((comp->CSR & config_mask(index)) != 0UL || (comp->FR & COMP_FILTER_CONFIG) != 0UL)
            {
                return fail(ATE_DIAG_ERROR_MISMATCH);
            }
        }
        /* 比较器均已关闭才解除旧OUT；仅操作本次三个脚，SWD/NRST/触发脚保持。 */
        release_output();
        analog_pin(inp);
        analog_pin(inm);
        analog_pin(out);
        active_output = out;
        gpio = gpio_at(out);
        shift = (out & 15U) * 2UL;
        MODIFY_REG(gpio->AFR[(out & 15U) / 8U], 15UL << ((out & 7U) * 4U),
                   (uint32_t)af << ((out & 7U) * 4U));
        gpio->OTYPER &= ~(1UL << (out & 15U));
        MODIFY_REG(gpio->OSPEEDR, 3UL << shift, 3UL << shift);
        if (analog_ready(inp) == 0U || analog_ready(inm) == 0U || analog_ready(out) == 0U ||
            (gpio->OTYPER & (1UL << (out & 15U))) != 0UL ||
            (gpio->OSPEEDR & (3UL << shift)) != (3UL << shift))
        {
            return fail(ATE_DIAG_ERROR_MISMATCH);
        }
        comp = comp_at(instance - 1U);
        expected = ((uint32_t)channel << COMP_CSR_INPSEL_Pos) | COMP_CSR_EN;
        /* 高速/非反相/INNSEL00/窗口关/迟滞关/消隐关/数字滤波关。 */
        comp->CSR = (comp->CSR & ~config_mask(instance - 1U)) | expected;
        if ((comp->CSR & (config_mask(instance - 1U) | COMP_CSR_LOCK)) != expected)
        {
            return fail(ATE_DIAG_ERROR_MISMATCH);
        }
        ATE430_StageTimerStart();
        ATE430_DiagStage(ATE_DIAG_STAGE_SYNC);
        if (settle() == 0U) { return 0U; }
        MODIFY_REG(gpio->MODER, 3UL << shift, 2UL << shift);
        if ((gpio->MODER & (3UL << shift)) != (2UL << shift) ||
            (gpio->AFR[(out & 15U) / 8U] & (15UL << ((out & 7U) * 4U))) !=
            ((uint32_t)af << ((out & 7U) * 4U)) ||
            (comp->CSR & (config_mask(instance - 1U) | COMP_CSR_LOCK)) != expected)
        {
            return fail(ATE_DIAG_ERROR_MISMATCH);
        }
        output_active = 1U;
        ATE430_DiagStage(ATE_DIAG_STAGE_OUTPUT_READY);
        /* 保持硬件AF输出，接收下一组四字段；CPU不判断模拟H/L或100ns延迟。 */
    }
}
