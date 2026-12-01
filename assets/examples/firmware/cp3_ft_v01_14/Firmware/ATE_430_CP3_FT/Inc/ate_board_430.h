#ifndef ATE_BOARD_430_H
#define ATE_BOARD_430_H

#include "py32f4xx.h"
#include "ate_core.h"
#include "ate_platform.h"
#include "ate_receiver.h"
#include "ate_config_430.h"
#include "ate_diag_430.h"
#include "ate_result_430.h"

/* 结果口由Keil编译目标选择，默认诊断目标无HH；CP/FT只在最终PASS接管。
 * FBIST与固件测试分开执行，BUSY/FAIL不接管结果口。 */

/* 这是有限轮询次数的保护上限，不是微秒值或被测时钟判限。
 * CPU/总线停住时不能靠此保证退出，仍由ATE整体超时处理。 */
#define ATE430_CLOCK_POLL_LIMIT       1000000UL

void ATE430_RefreshReceiveTimer(void);
void ATE430_RecordCoreError(ATE_Error error);
void TIM2_IRQHandler(void);

#endif
