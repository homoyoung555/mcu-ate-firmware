#ifndef ATE_CONFIG_430_H
#define ATE_CONFIG_430_H

#include <stdint.h>

/* CP1两脚联调目标固定PD10发送、第一组PC1，不访问FT配置页。 */
#ifndef ATE430_CP1_FIXED_CONFIG
#define ATE430_CP1_FIXED_CONFIG        0
#endif

/* V01_07：单套ABCDEF，每端口一个32位字：190C/1910/1914/1918/191C/1920。
 * 前三个字仍为magic/触发/DE标志。旧紧凑16位布局不能混用；48字节容器尾12字节不用。
 * 测试配置从FT page起始地址使用，共48字节。
 * 生产流程在出厂前清理该测试配置；集合固件只读取，不自动擦写FT。
 * CPU/SWD写擦FT受SM_LOCK限制，写入流程与普通读取分开。 */
#define ATE430_CONFIG_BASE            0x1FFF1900UL
#define ATE430_CONFIG_MAGIC           0x31455441UL /* 小端字节为ATE1。 */
#define ATE430_MAGIC_ADDRESS          (ATE430_CONFIG_BASE + 0UL)
#define ATE430_TRIGGER_ADDRESS        (ATE430_CONFIG_BASE + 4UL)
#define ATE430_CUSTOM_FLAG_ADDRESS    (ATE430_CONFIG_BASE + 8UL)
#define ATE430_CUSTOM_MASK_BASE       (ATE430_CONFIG_BASE + 12UL)
#define ATE430_GROUP1_MASK_BASE       ATE430_CUSTOM_MASK_BASE /* 旧01帧别名，只有一套ABCDEF。 */
#define ATE430_GROUP2_MASK_BASE       ATE430_CUSTOM_MASK_BASE /* 旧02帧别名，不另存第二组。 */
#define ATE430_CONFIG_BYTES           48U

/* 纯解析函数使用回调读取，便于主机验证FT布局和访问范围。 */
typedef uint32_t (*ATE430_Read32)(uint32_t address);
typedef uint16_t (*ATE430_Read16)(uint32_t address);
uint32_t ATE430_DecodeConfigValue(uint32_t address,
                                ATE430_Read32 read32,
                                ATE430_Read16 read16);

#endif
