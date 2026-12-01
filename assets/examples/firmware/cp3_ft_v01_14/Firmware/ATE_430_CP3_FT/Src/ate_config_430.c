#include "ate_core.h"
#include "ate_platform.h"
#include "ate_config_430.h"

/* 使用430真实GPIO地址；PF0为NRST，HSE输入PF1，LSE输入PD13。
 * 单套6个uint32_t，依次为A/B/C/D/E/F，每端口独占一个字；仅低16位为脚掩码。 */
static const ATE_PinProfile profile =
{
    ATE430_TRIGGER_ADDRESS,
    ATE430_CUSTOM_FLAG_ADDRESS,
    {ATE430_CUSTOM_MASK_BASE + 0UL, ATE430_CUSTOM_MASK_BASE + 4UL,
     ATE430_CUSTOM_MASK_BASE + 8UL, ATE430_CUSTOM_MASK_BASE + 12UL,
     ATE430_CUSTOM_MASK_BASE + 16UL, ATE430_CUSTOM_MASK_BASE + 20UL},
    {ATE430_GROUP1_MASK_BASE + 0UL, ATE430_GROUP1_MASK_BASE + 4UL,
     ATE430_GROUP1_MASK_BASE + 8UL, ATE430_GROUP1_MASK_BASE + 12UL,
     ATE430_GROUP1_MASK_BASE + 16UL, ATE430_GROUP1_MASK_BASE + 20UL},
    {ATE430_GROUP2_MASK_BASE + 0UL, ATE430_GROUP2_MASK_BASE + 4UL,
     ATE430_GROUP2_MASK_BASE + 8UL, ATE430_GROUP2_MASK_BASE + 12UL,
     ATE430_GROUP2_MASK_BASE + 16UL, ATE430_GROUP2_MASK_BASE + 20UL},
    {0x48000000UL, 0x48000400UL, 0x48000800UL,
     0x48000C00UL, 0x48001000UL, 0x48001400UL},
    {0U, 0U, 0U, 0U, 0U, 0xFE01U} /* PF0=NRST，PF9..15无实际PAD。 */,
    6U, 5U, 1U, 3U, 13U
};

const ATE_PinProfile *ATE_PlatformPinProfile(void)
{
    return &profile;
}

uint32_t ATE430_DecodeConfigValue(uint32_t address,
                                ATE430_Read32 read32,
                                ATE430_Read16 read16)
{
#if ATE430_CP1_FIXED_CONFIG
    /* 地址仅作为公共框架的配置键；本分支不调用读存储器回调。 */
    (void)read32;
    (void)read16;
    if (address == ATE430_TRIGGER_ADDRESS)
    {
        return 0x48000C0AUL; /* PD10，固定发送脚。 */
    }
    if (address == ATE430_CUSTOM_FLAG_ADDRESS)
    {
        return 0UL;
    }
    if (address >= ATE430_CUSTOM_MASK_BASE &&
        address < ATE430_CUSTOM_MASK_BASE + 24UL &&
        (address & 3UL) == 0UL)
    {
        /* 第一组C端口bit1即PC1；其余掩码为0，仍沿用组选01。 */
        return address == ATE430_GROUP1_MASK_BASE + 8UL ? 2UL : 0UL;
    }
    return 0xFFFFFFFFUL;
#else
    /* 先验证布局标记。FT未写配置、已擦除或布局不符时不回退固定触发脚。 */
    (void)read16; /* V01_07只读32位端口字，保留解析回调ABI。 */
    if (read32(ATE430_MAGIC_ADDRESS) != ATE430_CONFIG_MAGIC)
    {
        return 0xFFFFFFFFUL;
    }

    if (address == ATE430_TRIGGER_ADDRESS || address == ATE430_CUSTOM_FLAG_ADDRESS)
    {
        return read32(address);
    }

    /* V01_07按420写法每端口读一个32位字，公共框架只取低16位。
     * 严格限制在该配置区，不能将未经验证的地址当作内存指针。 */
    if (address >= ATE430_CUSTOM_MASK_BASE &&
        address < ATE430_CUSTOM_MASK_BASE + 24UL &&
        (address & 3UL) == 0UL)
    {
        return read32(address);
    }

    return 0xFFFFFFFFUL;
#endif
}

#ifndef ATE430_HOST_TEST
#if !ATE430_CP1_FIXED_CONFIG
static uint32_t read_ft32(uint32_t address)
{
    return *(volatile const uint32_t *)address;
}

static uint16_t read_ft16(uint32_t address)
{
    return *(volatile const uint16_t *)address;
}
#endif

uint32_t ATE_PlatformReadWord(uint32_t address)
{
#if ATE430_CP1_FIXED_CONFIG
    return ATE430_DecodeConfigValue(address, (ATE430_Read32)0, (ATE430_Read16)0);
#else
    return ATE430_DecodeConfigValue(address, read_ft32, read_ft16);
#endif
}
#endif
