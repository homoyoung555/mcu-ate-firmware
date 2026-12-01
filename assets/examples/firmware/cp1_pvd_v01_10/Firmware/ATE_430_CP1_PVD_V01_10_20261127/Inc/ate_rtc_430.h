#ifndef ATE_RTC_430_H
#define ATE_RTC_430_H

#include <stdint.h>

/* 11/00=LSI，01=LSI+HSE，02=LSI+LSE，03=全部，沿用旧发送语义。
 * HSE/LSE由ATE在PF1/PD13输入，旁路模式；不额外增加发送参数。
 * 内部函数同时接收本次触发脚，防止把活动触发脚改成外部时钟输入。 */
uint8_t ATE430_RtcRun(uint8_t mode, uint8_t trigger_port, uint8_t trigger_pin);
void RTC_IRQHandler(void);

/* TIM3保持1us计数，预算是软件保护窗口，不是RTC频率验收限值。
 * 每次等待小于TIM3的65536us回卷周期；CPU/时基失效仍由ATE整体超时兜底。 */
#define ATE430_RTC_LSI_READY_US  20000UL
#define ATE430_RTC_LSE_READY_US  50000UL
#define ATE430_RTC_HSE_READY_US  20000UL
#define ATE430_RTC_SYNC_US       20000UL
#define ATE430_RTC_OVERFLOW_US    5000UL
#define ATE430_RTC_SECOND_US      5000UL
#define ATE430_RTC_ALARM_US      50000UL
#ifndef ATE430_RTC_POLL_LIMIT
#define ATE430_RTC_POLL_LIMIT   1000000UL
#endif

#endif
