#ifndef ATE_ADC_DMA_430_H
#define ATE_ADC_DMA_430_H

#include <stdint.h>

#define ATE430_ADC_RESULT_ADDRESS 0x20006000UL
#define ATE430_ADC_DATA_ADDRESS   0x20006040UL
#define ATE430_ADC_MAX_SAMPLES    16U
#define ATE430_ADC_MAGIC          0x44434441UL
#define ATE430_ADC_EMPTY          0UL
#define ATE430_ADC_BUSY           1UL
#define ATE430_ADC_READY          2UL
#define ATE430_ADC_ERROR          3UL

/* 16个32位头字段，随后是16个16位原始样本。scatter固定、UNINIT，
 * 与公共诊断、普通RW/ZI和栈分开；主程序上电及每次请求先清有效状态。 */
typedef struct
{
    uint32_t magic;
    uint32_t version;
    uint32_t state;
    uint32_t error;
    uint32_t mode;
    uint32_t adc;
    uint32_t channel;
    uint32_t resolution;
    uint32_t requested;
    uint32_t completed;
    uint32_t data_address;
    uint32_t sample_bytes;
    uint32_t data_bytes;
    uint32_t adc_clock_hz;
    uint32_t sample_time_code;
    uint32_t flags;
    uint16_t samples[ATE430_ADC_MAX_SAMPLES];
} ATE430_AdcResult;

extern volatile ATE430_AdcResult g_ate430_adc_result;
void ATE430_AdcInvalidate(void);
uint8_t ATE430_AdcDmaRun(void);

#endif
