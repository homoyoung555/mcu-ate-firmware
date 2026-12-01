#include "ate_core.h"
#include "ate_platform.h"

volatile ATE_Diagnostics g_ate_diag;

ATE_Error ATE_DecodeTrigger(const ATE_PinProfile *profile,
                           ATE_ReadWordFunction read_word,
                           ATE_Trigger *trigger)
{
    uint32_t raw_value;
    uint32_t gpio_base;
    uint8_t port;

    raw_value = read_word(profile->trigger_address);
    gpio_base = raw_value & 0xFFFFFFF0UL;

    trigger->encoded_value = raw_value;
    trigger->port_index = 0xFFU;
    trigger->pin_index = (uint8_t)(raw_value & 0x0FUL);

    for (port = 0U; port < profile->port_count; port++)
    {
        if (gpio_base == profile->gpio_base[port])
        {
            trigger->port_index = port;

            /* 不接受复位脚；420 配置表把 PD11 留给 NRST。 */
            if ((profile->excluded_pins[port] & (1UL << trigger->pin_index)) != 0U)
            {
                return ATE_ERROR_TRIGGER_CONFIG;
            }

            /* 430结果口由平台校验PE3/PE5，PA13/14在此产品不是SWD脚。 */

            return ATE_ERROR_NONE;
        }
    }

    /* OTP 擦除值或非法地址不能当指针访问，保留错误记录供调试。 */
    return ATE_ERROR_TRIGGER_CONFIG;
}

ATE_Error ATE_SelectPinGroup(const ATE_PinProfile *profile,
                            ATE_ReadWordFunction read_word,
                            uint8_t received_group)
{
    const uint32_t *mask_addresses;
    uint32_t encoded_pin;
    uint16_t mask;
    uint8_t port;
    uint8_t pin;

    g_ate_diag.received_group = received_group;
    g_ate_diag.custom_flag = read_word(profile->custom_flag_address);

    /* 完整保留 420 的优先级：先消费组选字节，再看 OTP 的 DE 标志。
     * OTP==DE 时，即使收到 01/02，实际仍使用自定义引脚表。 */
    if (g_ate_diag.custom_flag == 0xDEUL)
    {
        mask_addresses = profile->custom_mask_address;
        g_ate_diag.effective_group = 0xDEU;
    }
    else if (received_group == 0x01U)
    {
        mask_addresses = profile->group1_mask_address;
        g_ate_diag.effective_group = 0x01U;
    }
    else if (received_group == 0x02U)
    {
        mask_addresses = profile->group2_mask_address;
        g_ate_diag.effective_group = 0x02U;
    }
    else
    {
        return ATE_ERROR_GROUP;
    }

    g_ate_diag.selected_pin_count = 0U;

    for (port = 0U; port < profile->port_count; port++)
    {
        /* 与旧工程 uint16_t A_pin/B_pin/... 的赋值规则相同，只取低16位。 */
        mask = (uint16_t)read_word(mask_addresses[port]);
        mask &= (uint16_t)~profile->excluded_pins[port];
        g_ate_diag.selected_masks[port] = mask;

        /* 只枚举测试对象，不把组号解释成 GPIO 的 AF 复用编号。 */
        for (pin = 0U; pin < 16U; pin++)
        {
            if ((mask & (1UL << pin)) != 0U)
            {
                encoded_pin = profile->gpio_base[port] + pin;
                g_ate_diag.selected_pins[g_ate_diag.selected_pin_count] = encoded_pin;
                g_ate_diag.selected_pin_count++;
            }
        }
    }

    g_ate_diag.hse_selected = (uint8_t)
        ((g_ate_diag.selected_masks[profile->hse_port] & (1UL << profile->hse_pin)) != 0U);

    g_ate_diag.lse_selected = (uint8_t)
        ((g_ate_diag.selected_masks[profile->lse_port] & (1UL << profile->lse_pin)) != 0U);

    return ATE_ERROR_NONE;
}

uint32_t ATE_TimerReload(uint32_t timer_clock_hz)
{
    /* 原 420：ARR = 84 * (TIM_CLK / 1000000)，实际周期为 ARR+1 个计数。
     * 不擅自改成 84us 精确值，保证与旧配置的计算方式一致。 */
    return 84UL * (timer_clock_hz / 1000000UL);
}

uint8_t ATE_ReceiveByte(void)
{
    uint8_t value;

    value = ATE_PlatformReceiveByte();

    g_ate_diag.last_byte = value;
    g_ate_diag.received_count++;

    if (g_ate_diag.trace_stored < ATE_TRACE_CAPACITY)
    {
        g_ate_diag.received_bytes[g_ate_diag.trace_stored] = value;
        g_ate_diag.trace_stored++;
    }

    return value;
}

static ATE_Error verify_magic_parameters(void)
{
    uint8_t first;
    uint8_t second;

    /* F0：最小闭环。两个参数都接收后再比较，便于观察是否发生字节错位。 */
    first = ATE_ReceiveByte();
    g_ate_diag.step_index = 1U;

    second = ATE_ReceiveByte();
    g_ate_diag.step_index = 2U;

    if (first != 0xA5U || second != 0x5AU)
    {
        return ATE_ERROR_PARAMETER;
    }

    return ATE_ERROR_NONE;
}

static ATE_Error verify_all_byte_values(void)
{
    uint16_t expected;
    uint8_t received;

    /* F1：连续接收 00～FF，覆盖前导之后所有可能的数据字节。 */
    for (expected = 0U; expected < 256U; expected++)
    {
        g_ate_diag.step_index = expected;
        received = ATE_ReceiveByte();

        if (received != (uint8_t)expected)
        {
            return ATE_ERROR_SEQUENCE;
        }
    }

    return ATE_ERROR_NONE;
}

static ATE_Error verify_continuous_parameters(void)
{
    uint8_t index;
    uint8_t value;
    uint8_t inverse;
    uint8_t expected_inverse;

    /* F2：同一测试项接收16对参数，不重新发送组选和测试编号。
     * 第n对为 n、n的按位反码，可覆盖多次参数接收之间的状态复位。 */
    for (index = 0U; index < 16U; index++)
    {
        g_ate_diag.step_index = index;
        value = ATE_ReceiveByte();
        inverse = ATE_ReceiveByte();
        expected_inverse = (uint8_t)(255U - index);

        if (value != index || inverse != expected_inverse)
        {
            return ATE_ERROR_PARAMETER;
        }
    }

    return ATE_ERROR_NONE;
}

static ATE_Error verify_clock_changes(void)
{
    static const uint8_t expected_sequence[5] = {1U, 2U, 3U, 4U, 1U};
    ATE_Error error;
    uint8_t index;
    uint8_t choice;

    /* F3：收到频率选择后切换 HSI，再用新时钟接收下一个参数。
     * 对应 8M→16M→24M→48M→8M；每次都更新 TIM2/TIM3 的时间基准。 */
    for (index = 0U; index < 5U; index++)
    {
        g_ate_diag.step_index = index;
        choice = ATE_ReceiveByte();

        if (choice != expected_sequence[index])
        {
            return ATE_ERROR_PARAMETER;
        }

        error = ATE_PlatformSetClock(choice);

        if (error != ATE_ERROR_NONE)
        {
            return error;
        }
    }

    return ATE_ERROR_NONE;
}

static ATE_Error verify_selected_masks(const ATE_PinProfile *profile)
{
    uint8_t high_byte;
    uint8_t low_byte;
    uint8_t port;
    uint16_t expected_mask;

    /* F4：ATE 发回期望的实际引脚掩码，固件逐组比较。
     * 420为 PA/PB/PC/PD 共8字节，每个16位掩码先高后低。
     * 不驱动被选中的测试IO，避免通信验证时改变板上外部电路状态。 */
    for (port = 0U; port < profile->port_count; port++)
    {
        g_ate_diag.step_index = port;
        high_byte = ATE_ReceiveByte();
        low_byte = ATE_ReceiveByte();
        expected_mask = (uint16_t)(((uint16_t)high_byte << 8) | low_byte);

        if (expected_mask != g_ate_diag.selected_masks[port])
        {
            return ATE_ERROR_GROUP_READBACK;
        }
    }

    return ATE_ERROR_NONE;
}

static ATE_Error dispatch_verification(const ATE_PinProfile *profile)
{
    /* F0～F4 只属于本验证工程，不占用旧发布版的外设测试编号。 */
    switch (g_ate_diag.command)
    {
        case 0xF0U:
            return verify_magic_parameters();

        case 0xF1U:
            return verify_all_byte_values();

        case 0xF2U:
            return verify_continuous_parameters();

        case 0xF3U:
            return verify_clock_changes();

        case 0xF4U:
            return verify_selected_masks(profile);

        default:
            return ATE_ERROR_UNKNOWN_COMMAND;
    }
}

ATE_Error ATE_RunVerification(void)
{
    const ATE_PinProfile *profile;
    ATE_Trigger trigger;
    ATE_Error error;
    uint8_t group;

    /* 每次上电只运行一个验证项；接收轨迹保留在SRAM，直至下次复位。 */
    g_ate_diag.stage = ATE_STAGE_READ_CONFIG;
    profile = ATE_PlatformPinProfile();

    error = ATE_DecodeTrigger(profile, ATE_PlatformReadWord, &trigger);
    g_ate_diag.trigger = trigger;

    if (error != ATE_ERROR_NONE)
    {
        g_ate_diag.error = error;
        g_ate_diag.stage = ATE_STAGE_ERROR;
        return error;
    }

    g_ate_diag.stage = ATE_STAGE_INITIALIZE;
    error = ATE_PlatformInitialize(&trigger);

    if (error != ATE_ERROR_NONE)
    {
        /* 握手之前的配置错误不接管SWD状态脚，便于调试器连接检查。 */
        g_ate_diag.error = error;
        g_ate_diag.stage = ATE_STAGE_ERROR;
        return error;
    }

    g_ate_diag.stage = ATE_STAGE_HANDSHAKE;
    ATE_PlatformWaitHandshake();

    g_ate_diag.stage = ATE_STAGE_GROUP;
    group = ATE_ReceiveByte();
    error = ATE_SelectPinGroup(profile, ATE_PlatformReadWord, group);

    if (error == ATE_ERROR_NONE)
    {
        /* 在等待编号之前准备旧接口的引脚变量，避免编号收完后再拷贝
         * 引脚表，额外延迟旧测试第一次参数接收。 */
        ATE_PlatformApplyPinGroup();
        g_ate_diag.stage = ATE_STAGE_COMMAND;
        g_ate_diag.command = ATE_ReceiveByte();

        /* 旧测试自行控制状态脚，尤其HSI/PLL不输出统一的HH。
         * 进入旧测试前不抢先输出LL；即使它返回，也不覆盖其最终状态。 */
        g_ate_diag.stage = ATE_STAGE_LEGACY_RUNNING;

        if (ATE_PlatformRunLegacyCase(g_ate_diag.command) != 0U)
        {
            g_ate_diag.stage = ATE_STAGE_LEGACY_RETURNED;
            return ATE_ERROR_NONE;
        }

        g_ate_diag.stage = ATE_STAGE_PARAMETERS;
        ATE_PlatformSetStatus(ATE_STATUS_BUSY);
        error = dispatch_verification(profile);
    }

    g_ate_diag.error = error;

    if (error == ATE_ERROR_NONE)
    {
        g_ate_diag.stage = ATE_STAGE_COMPLETE;
        ATE_PlatformSetStatus(ATE_STATUS_PASS);
    }
    else
    {
        g_ate_diag.stage = ATE_STAGE_ERROR;
        ATE_PlatformSetStatus(ATE_STATUS_FAIL);
    }

    return error;
}
