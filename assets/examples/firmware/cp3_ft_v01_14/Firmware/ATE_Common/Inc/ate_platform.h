#ifndef ATE_PLATFORM_H
#define ATE_PLATFORM_H

#include "ate_core.h"

/* 420 工程实现这几个接口；以后移植 430 时替换平台文件，公共逻辑保持不变。 */
const ATE_PinProfile *ATE_PlatformPinProfile(void);
uint32_t ATE_PlatformReadWord(uint32_t address);
ATE_Error ATE_PlatformInitialize(const ATE_Trigger *trigger);
void ATE_PlatformWaitHandshake(void);
uint8_t ATE_PlatformReceiveByte(void);
void ATE_PlatformSetStatus(ATE_Status status);
ATE_Error ATE_PlatformSetClock(uint8_t frequency_choice);
void ATE_PlatformApplyPinGroup(void);

/* 返回1表示旧测试项已经接管执行；其波形、循环和结束状态由旧测试自己决定。 */
uint8_t ATE_PlatformRunLegacyCase(uint8_t command);

#endif
