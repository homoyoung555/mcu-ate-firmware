#ifndef ATE_HSI_STARTUP_430_H
#define ATE_HSI_STARTUP_430_H

#include "ate_stage430.h"

#define ATE430_HSI_CAPTURE_COUNT 64U
#define ATE430_HSI_WINDOW_WAIT    0U
#define ATE430_HSI_WINDOW_PASS    1U
#define ATE430_HSI_WINDOW_RANGE   2U
#define ATE430_HSI_WINDOW_COVERAGE 3U

uint8_t ATE430_HsiStartupRun(void);
uint8_t ATE430_HsiStartupStopped(uint16_t low_ticks, uint16_t active_us);
uint8_t ATE430_HsiStartupWindow(volatile const uint16_t *samples, uint8_t count,
                               uint8_t before_sleep, uint16_t wake, uint8_t range);

#endif
