#ifndef ATE_BKP_430_H
#define ATE_BKP_430_H

#include <stdint.h>

/* 与420接口兼容：13/01写保持图形，13/02只检查保持，13/03为新BDRST清零。
 * 一次调用完成一项；返回1表示CPU检查通过，返回0时首错已写公共诊断字。
 * 本函数不操作结果脚，也不复位CPU/上下电。 */
uint8_t ATE430_BkpRun(uint8_t mode);

#ifndef ATE430_BKP_POLL_LIMIT
/* 有限轮询保护次数，不是微秒数或新的RTC频率判限。 */
#define ATE430_BKP_POLL_LIMIT 1000000UL
#endif

#endif
