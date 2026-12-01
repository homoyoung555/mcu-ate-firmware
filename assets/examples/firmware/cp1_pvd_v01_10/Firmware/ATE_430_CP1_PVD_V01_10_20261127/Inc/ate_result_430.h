#ifndef ATE_RESULT_430_H
#define ATE_RESULT_430_H

#include <stdint.h>

/* IOMUX v1.7.4：PE3=SWDIO，PE5=默认SWCLK，PE7=备用SWCLK。
 * 仅编译选择实际已使用的口；不读旧手册脚号、不自动修改选项字节。
 * 2026-10-28用户确认CP1仅PD10/PC1可用，PD7/8/9保留FBIST。
 * 新CP1目标固定PD10接收，最终PD10+PC1输出；旧CP_PD89仅保留历史配置。 */
#define ATE430_RESULT_DIAGNOSTIC       0
#define ATE430_RESULT_FT_PE5           1
#define ATE430_RESULT_FT_PE7           2
#define ATE430_RESULT_CP_PD89          3
#define ATE430_RESULT_CP_PD10_PC1      4

#ifndef ATE430_RESULT_ROUTE
#define ATE430_RESULT_ROUTE           ATE430_RESULT_DIAGNOSTIC
#endif

#if ATE430_RESULT_ROUTE < 0 || ATE430_RESULT_ROUTE > 4
#error "Unsupported PCD102 result route"
#endif

/* 在配置触发脚之前检查，冲突时调用方记录EE09，不改变读口。 */
uint8_t ATE430_ResultTriggerAllowed(uint8_t port_index, uint8_t pin_index);

/* 结果脚/FBIST保留脚不能被低功耗整理成模拟态；PC1可在输出前作唤醒输入。 */
uint8_t ATE430_ResultPinReserved(uint8_t port_index, uint8_t pin_index);
uint8_t ATE430_ResultWakeAllowed(uint8_t port_index, uint8_t pin_index);

/* 只由最终CPU检查完成路径调用。PP非32或EE非零时不写任何GPIO。
 * 诊断目标不输出；CP/FT目标预置高电平后才使能推挽输出，无LL完成脉冲。 */
void ATE430_ResultPublishPass(void);

/* IWDG硬件测试专用LH，只有15033200才接管；表示本轮硬件复位已验证且
 * 恢复软件模式已编程完成，仍需ATE再次POR加载。默认诊断目标仍不输出。 */
void ATE430_ResultPublishIwdgHardware(void);

#endif
