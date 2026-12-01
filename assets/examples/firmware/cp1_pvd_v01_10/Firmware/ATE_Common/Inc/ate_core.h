#ifndef ATE_CORE_H
#define ATE_CORE_H

#include <stdint.h>

#define ATE_MAX_PORTS             6U
#define ATE_MAX_SELECTED_PINS     96U
#define ATE_TRACE_CAPACITY        512U

typedef enum
{
    ATE_STAGE_BOOT,
    ATE_STAGE_READ_CONFIG,
    ATE_STAGE_INITIALIZE,
    ATE_STAGE_HANDSHAKE,
    ATE_STAGE_GROUP,
    ATE_STAGE_COMMAND,
    ATE_STAGE_PARAMETERS,
    ATE_STAGE_COMPLETE,
    ATE_STAGE_ERROR,
    ATE_STAGE_LEGACY_RUNNING,
    ATE_STAGE_LEGACY_RETURNED
} ATE_Stage;

typedef enum
{
    ATE_ERROR_NONE,
    ATE_ERROR_TRIGGER_CONFIG,
    ATE_ERROR_CLOCK_CONFIG,
    ATE_ERROR_GROUP,
    ATE_ERROR_UNKNOWN_COMMAND,
    ATE_ERROR_PARAMETER,
    ATE_ERROR_SEQUENCE,
    ATE_ERROR_GROUP_READBACK
} ATE_Error;

typedef enum
{
    ATE_STATUS_BUSY,
    ATE_STATUS_PASS,
    ATE_STATUS_FAIL
} ATE_Status;

typedef struct
{
    uint32_t encoded_value;       /* 420 旧格式：GPIO_BASE | 引脚号。 */
    uint8_t port_index;           /* 0=A，1=B，以此类推。 */
    uint8_t pin_index;            /* 0～15。 */
} ATE_Trigger;

/* 芯片专属的配置位置由平台文件提供，公共代码不固定 430 的 OTP 地址。 */
typedef struct
{
    uint32_t trigger_address;
    uint32_t custom_flag_address;
    uint32_t custom_mask_address[ATE_MAX_PORTS];
    uint32_t group1_mask_address[ATE_MAX_PORTS];
    uint32_t group2_mask_address[ATE_MAX_PORTS];
    uint32_t gpio_base[ATE_MAX_PORTS];
    uint16_t excluded_pins[ATE_MAX_PORTS];
    uint8_t port_count;
    uint8_t hse_port;
    uint8_t hse_pin;
    uint8_t lse_port;
    uint8_t lse_pin;
} ATE_PinProfile;

/* 诊断记录只存在 SRAM，不会写 Flash 或 OTP。
 * 首次联调可从这里确认：收到了哪些字节、选中了哪一组、在哪一步失败。 */
typedef struct
{
    ATE_Stage stage;
    ATE_Error error;
    ATE_Trigger trigger;
    uint32_t custom_flag;
    uint8_t received_group;
    uint8_t effective_group;
    uint8_t command;
    uint8_t last_byte;
    uint8_t hse_selected;
    uint8_t lse_selected;
    uint8_t current_clock_choice;
    uint16_t selected_masks[ATE_MAX_PORTS];
    uint32_t selected_pins[ATE_MAX_SELECTED_PINS];
    uint16_t selected_pin_count;
    uint16_t step_index;
    uint32_t received_count;
    uint16_t trace_stored;
    uint8_t received_bytes[ATE_TRACE_CAPACITY];
    uint32_t rejected_preambles;
    uint32_t timer_clock_hz;
    uint32_t timer_arr;
} ATE_Diagnostics;

extern volatile ATE_Diagnostics g_ate_diag;

typedef uint32_t (*ATE_ReadWordFunction)(uint32_t address);

ATE_Error ATE_DecodeTrigger(const ATE_PinProfile *profile,
                           ATE_ReadWordFunction read_word,
                           ATE_Trigger *trigger);

ATE_Error ATE_SelectPinGroup(const ATE_PinProfile *profile,
                            ATE_ReadWordFunction read_word,
                            uint8_t received_group);

uint32_t ATE_TimerReload(uint32_t timer_clock_hz);
uint8_t ATE_ReceiveByte(void);
ATE_Error ATE_RunVerification(void);

#endif
