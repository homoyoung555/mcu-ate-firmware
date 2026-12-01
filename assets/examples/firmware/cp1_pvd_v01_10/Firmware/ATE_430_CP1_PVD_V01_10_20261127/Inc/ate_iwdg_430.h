#ifndef ATE_IWDG_430_H
#define ATE_IWDG_430_H

#include <stdint.h>

/* 这是执行状态，不是新增ATE命令/诊断字段。模式仍为15/03、15/04。 */
#define ATE430_IWDG_NORMAL          0U
#define ATE430_IWDG_WAIT_RESET      1U
#define ATE430_IWDG_WAIT_POWER      2U
#define ATE430_IWDG_SOFTWARE_PASS   3U
#define ATE430_IWDG_HARDWARE_PASS   4U
#define ATE430_IWDG_FAILURE         5U

/* BKPDR4只作本项跨IWDG复位的阶段依据，不增加公开SRAM诊断容量。
 * 不要求它跨ATE完整断电保持，也不与BKP/RTC测试或低功耗续测嵌套。 */
#define ATE430_IWDG_MARKER_SOFTWARE 0x49574404UL
#define ATE430_IWDG_MARKER_HARDWARE 0x49574403UL

#ifndef ATE430_IWDG_POLL_LIMIT
#define ATE430_IWDG_POLL_LIMIT      1000000UL
#endif

/* EarlyBoot在SystemInit、普通BOOT及C运行库初始化之前调用。
 * 全调用链只用当前栈、Flash常量、外设及公开4字节，不依赖已初始化全局变量。 */
uint8_t ATE430_IwdgEarlyBoot(void);
uint8_t ATE430_IwdgRun(uint8_t mode);
void ATE430_IwdgHold(uint8_t action);

#endif
