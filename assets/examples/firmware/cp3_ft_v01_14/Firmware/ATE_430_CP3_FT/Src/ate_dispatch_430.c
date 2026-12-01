#include "ate_core.h"
#include "ate_platform.h"
#include "ate_diag_430.h"
#include "ate_bkp_430.h"
#include "ate_rtc_430.h"
#include "ate_iwdg_430.h"
#include "ate_cp1_430.h"
#include "ate_stage430.h"
#include "ate_adc_dma_430.h"

void ATE_PlatformApplyPinGroup(void)
{
    /* BKP不依赖外部IO；RTC的外部时钟由其组合参数和固定OSC输入脚决定。 */
}

uint8_t ATE_PlatformRunLegacyCase(uint8_t command)
{
    uint8_t mode;
    uint8_t passed;

    if (command == 0x08U)
    {
        /* ADC交接以SRAM状态字为准，保留原生SWD，不发布通用HH。 */
        passed = ATE430_AdcDmaRun();
        g_ate_diag.error = passed != 0U ? ATE_ERROR_NONE : ATE_ERROR_PARAMETER;
        return 1U;
    }
    if (ATE430_StageDispatch(command) != 0U)
    {
        return 1U;
    }

    if (command != 0x13U && command != 0x11U && command != 0x15U &&
        command != 0x0CU && command != 0x0DU && command != 0x1AU && command != 0x1BU)
    {
        return 0U;
    }

    /* 不改420共享分派。返回1只表示本平台已处理，绝不代表检查一定通过。 */
    g_ate_diag.stage = ATE_STAGE_PARAMETERS;
    ATE_PlatformSetStatus(ATE_STATUS_BUSY);
    /* 0C的A5是持续监测结束字节，1B固定CP1 144MHz；两者没有前置参数。 */
    mode = (command == 0x0CU || command == 0x0DU || command == 0x1BU) ? 0U : ATE_ReceiveByte();
    if (command == 0x15U)
    {
        /* 预期复位/ATE重上电期间不能走通用PASS；结果在启动续测完成后发布。 */
        ATE430_IwdgHold(ATE430_IwdgRun(mode));
        return 1U;
    }
    if (command == 0x0DU)
    {
        passed = ATE430_Cp1PowerRun();
    }
    else if (command == 0x0CU)
    {
        passed = ATE430_LsiRun();
    }
    else if (command == 0x1AU || command == 0x1BU)
    {
        passed = ATE430_Cp1Flash(command == 0x1BU ? 1U : 0U, mode);
    }
    else if (command == 0x13U)
    {
        passed = ATE430_BkpRun(mode);
    }
    else
    {
        passed = ATE430_RtcRun(mode, g_ate_diag.trigger.port_index,
                              g_ate_diag.trigger.pin_index);
    }

    if (passed != 0U)
    {
        g_ate_diag.error = ATE_ERROR_NONE;
        ATE_PlatformSetStatus(ATE_STATUS_PASS);
    }
    else
    {
        switch (ATE430_DiagRead() & 0xFFUL)
        {
            case ATE_DIAG_ERROR_PARAMETER:
                g_ate_diag.error = ATE_ERROR_PARAMETER;
                break;
            case ATE_DIAG_ERROR_MISMATCH:
                g_ate_diag.error = ATE_ERROR_SEQUENCE;
                break;
            default:
                g_ate_diag.error = ATE_ERROR_CLOCK_CONFIG;
                break;
        }
        ATE_PlatformSetStatus(ATE_STATUS_FAIL);
    }
    return 1U;
}
