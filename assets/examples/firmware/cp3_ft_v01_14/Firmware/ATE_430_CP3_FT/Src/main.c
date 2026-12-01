#include "ate_board_430.h"
#include "ate_adc_dma_430.h"

int main(void)
{
    ATE_Error error;

    /* SystemInit已优先处理POWER/IWDG复位续测，普通启动才进入集合接收。
     * CP1接入LSI、POWER、Flash HF/RWW；全48KB SRAM使用独立零栈工程。 */
    ATE430_DiagMark(ATE_DIAG_TEST_FRAMEWORK, 0U, ATE_DIAG_STAGE_CONFIG);
    ATE430_AdcInvalidate(); /* 上电先撤销上次SRAM样本有效性。 */
    DBGMCU->CR1 = 0UL;
    error = ATE_RunVerification();

    /* 共享框架对平台已处理项返回NONE；该项的失败由平台单独保留。 */
    if (error == ATE_ERROR_NONE)
    {
        error = g_ate_diag.error;
    }

    /* 握手前出错也要记录；已有更具体首错时不会被通用错误覆盖。 */
    ATE430_RecordCoreError(error);

    for (;;)
    {
        /* 一次性入口保持现场，不自动清错、重试或覆盖诊断记录。 */
    }
}
