#ifndef ATE_DIAG_430_H
#define ATE_DIAG_430_H

#include <stdint.h>

/* 对外接口仅此4字节，布局依据DIAG-CODES-001 v1.0.0。
 * 地址是430集合工程的产品配置，不是其他芯片的默认地址。 */
#define ATE430_DIAG_ADDRESS          0x20000000UL
#define ATE430_DIAG_SENTINEL         0xFFFFFFFFUL
#define ATE430_DIAG_BOOT             0x00000100UL

/* TT是稳定的逻辑测试号。旧HSI/PLL命令转到Clock Check时使用18，
 * 独立Trim的1C仅是诊断身份，不新增集合发送命令。 */
#define ATE_DIAG_TEST_FRAMEWORK      0x00U
#define ATE_DIAG_TEST_ADC            0x08U
#define ATE_DIAG_TEST_OPA            0x0BU
#define ATE_DIAG_TEST_LSI_PERIOD     0x0CU
#define ATE_DIAG_TEST_PWR            0x0DU
#define ATE_DIAG_TEST_PVD            0x0EU
#define ATE_DIAG_TEST_HSI_STARTUP    0x0FU
#define ATE_DIAG_TEST_RCC            0x10U
#define ATE_DIAG_TEST_RTC            0x11U
#define ATE_DIAG_TEST_RCC2           0x12U
#define ATE_DIAG_TEST_BKP            0x13U
#define ATE_DIAG_TEST_EXTI           0x14U
#define ATE_DIAG_TEST_IWDG           0x15U
#define ATE_DIAG_TEST_LPTIM          0x16U
#define ATE_DIAG_TEST_DAC            0x17U
#define ATE_DIAG_TEST_CLOCK          0x18U
#define ATE_DIAG_TEST_COMP           0x19U
#define ATE_DIAG_TEST_FLASH_HF       0x1AU
#define ATE_DIAG_TEST_FLASH_RWW      0x1BU
#define ATE_DIAG_TEST_HSI_TRIM       0x1CU

#define ATE_DIAG_STAGE_BOOT          0x01U
#define ATE_DIAG_STAGE_COMMAND       0x02U
#define ATE_DIAG_STAGE_PARAMETERS    0x03U
#define ATE_DIAG_STAGE_CONFIG        0x10U
#define ATE_DIAG_STAGE_CLOCK_READY   0x11U
#define ATE_DIAG_STAGE_SYNC          0x12U
#define ATE_DIAG_STAGE_OPERATION     0x20U
#define ATE_DIAG_STAGE_ENTER_SLEEP   0x21U
#define ATE_DIAG_STAGE_MONITOR       0x23U
#define ATE_DIAG_STAGE_TAIL          0x24U
#define ATE_DIAG_STAGE_RESTORE       0x30U
#define ATE_DIAG_STAGE_OUTPUT_READY  0x31U
#define ATE_DIAG_STAGE_COMPLETE      0x32U
#define ATE_DIAG_STAGE_FLASH_ERASE   0x40U
#define ATE_DIAG_STAGE_FLASH_FF      0x41U
#define ATE_DIAG_STAGE_FLASH_PROGRAM 0x42U
#define ATE_DIAG_STAGE_FLASH_COMPARE 0x43U
#define ATE_DIAG_STAGE_FLASH_RWW     0x44U
#define ATE_DIAG_STAGE_SAVE          0x50U
#define ATE_DIAG_STAGE_VERIFY_SAVE   0x51U
#define ATE_DIAG_STAGE_RESTORE_MODE  0x52U

#define ATE_DIAG_ERROR_NONE          0x00U
#define ATE_DIAG_ERROR_PARAMETER     0x01U
#define ATE_DIAG_ERROR_CLOCK_TIMEOUT 0x02U
#define ATE_DIAG_ERROR_SYNC_TIMEOUT  0x03U
#define ATE_DIAG_ERROR_TIMEOUT       0x04U
#define ATE_DIAG_ERROR_MISMATCH      0x05U
#define ATE_DIAG_ERROR_SOURCE        0x06U
#define ATE_DIAG_ERROR_LOST_SAMPLE   0x07U
#define ATE_DIAG_ERROR_COVERAGE      0x08U
#define ATE_DIAG_ERROR_RESOURCE      0x09U
#define ATE_DIAG_ERROR_HARDWARE      0x0AU
#define ATE_DIAG_ERROR_ENTRY         0x0BU
#define ATE_DIAG_ERROR_FATAL         0xE0U

extern volatile uint32_t g_ate430_diag_word;

/* 仅新的正常启动调用Boot，显式覆盖ATE哨兵/上次运行记录。
 * 未来接入低功耗复位续测时，应先完成早期取证，再选择本次启动打点；
 * SRAM自身独立测试不编入或调用本模块。 */
void ATE430_DiagBoot(void);
void ATE430_DiagMark(uint8_t test, uint8_t subtest, uint8_t stage);
void ATE430_DiagStage(uint8_t stage);
void ATE430_DiagFail(uint8_t error);
uint32_t ATE430_DiagRead(void);

/* 有限寄存器等待：打点一次，成功返回1，耗尽保护次数后锁存错误返回0。
 * poll_limit不是微秒；实际超时判限/ATE预算按产品时钟另外确定。 */
uint8_t ATE430_WaitRegister(volatile const uint32_t *reg,
                            uint32_t mask,
                            uint32_t expected,
                            uint32_t poll_limit,
                            uint8_t stage,
                            uint8_t timeout_error);

#endif
