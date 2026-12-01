#ifndef ATE_DAC_430_H
#define ATE_DAC_430_H

#include <stdint.h>

/* 17：CH、BUFFER、VREF、码高、码低；连续请求仍是完整五字节。 */
uint8_t ATE430_DacRun(void);
uint8_t ATE430_DacOutputActive(void);

#endif
