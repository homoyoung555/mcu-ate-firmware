#ifndef ATE_STAGE430_H
#define ATE_STAGE430_H

#include "ate_board_430.h"

/* CP3/FT首批执行体。普通一次性项完成后由既有结果层发布HH；
 * 持续测频只发布诊断31就绪，不把配置完成当成频率PASS。 */
uint8_t ATE430_StageDispatch(uint8_t command);
uint8_t ATE430_ExtiRun(void);
uint8_t ATE430_LptimRun(void);
uint8_t ATE430_ClockCheck(void);
/* 仅PLL输出测频时启用，普通接收保持原协议；掉锁锁存到复位。 */
uint8_t ATE430_ClockMonitorActive(void);
uint8_t ATE430_ClockMonitorPoll(void);
uint8_t ATE430_ClockLegacy(uint8_t command);
uint8_t ATE430_PvdRun(void);
uint8_t ATE430_StagePinAllowed(uint8_t port, uint8_t pin);
void ATE430_StageTimerStart(void);
uint8_t ATE430_StageExpired(uint16_t start, uint32_t us, uint32_t *polls);
uint8_t ATE430_StageWait(volatile const uint32_t *reg, uint32_t mask,
                        uint32_t value, uint32_t us, uint8_t error);
uint8_t ATE430_StageFail(uint8_t error);
void EXTI0_IRQHandler(void);
void EXTI1_IRQHandler(void);
void EXTI2_IRQHandler(void);
void EXTI3_IRQHandler(void);
void EXTI4_IRQHandler(void);
void EXTI9_5_IRQHandler(void);
void EXTI15_10_IRQHandler(void);
void LPTIM_IRQHandler(void);

#endif
