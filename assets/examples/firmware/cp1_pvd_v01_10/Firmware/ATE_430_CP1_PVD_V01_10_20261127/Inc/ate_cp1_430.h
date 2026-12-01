#ifndef ATE_CP1_430_H
#define ATE_CP1_430_H

#include <stdint.h>

/* CP1主表R88～92；频点/48KB由用户2026-10-26确认。 */
uint8_t ATE430_Cp1Clock(uint32_t mhz, uint8_t boost);
/* 纯MR RUN：Normal192MHz/latency7，Boost256MHz/latency9。 */
uint8_t ATE430_PowerRunClock(uint8_t boost);
uint8_t ATE430_Cp1Flash(uint8_t rww, uint8_t condition);
/* CP1 PVD选档后持续输出PD10/PC1，不返回通用PASS。 */
uint8_t ATE430_Cp1PvdRun(void);
uint8_t ATE430_LsiRun(void);
void ATE430_LsiReceiveTick(void);
void TIM8_CC_IRQHandler(void);

/* 非阻塞地复用原TIM2字节状态机，供LSI采集和结束发送同时进行。 */
void ATE430_AsyncReceiveBegin(void);
void ATE430_AsyncReceivePoll(void);
void ATE430_AsyncReceiveStop(void);

/* 低功耗扩展在普通BOOT及普通IWDG Run续测之前取证。 */
uint8_t ATE430_Cp1PowerEarlyBoot(void);
uint8_t ATE430_Cp1PowerRun(void);

#endif
