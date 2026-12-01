#include "ate_stage430.h"
#include "ate_hsi_startup_430.h"
#include "ate_comp_430.h"
#include "ate_dac_430.h"

uint8_t ATE430_StageFail(uint8_t error)
{
    ATE430_DiagFail(error);
    return 0U;
}

uint8_t ATE430_StagePinAllowed(uint8_t port, uint8_t pin)
{
    if (port >= 6U || pin >= 16U || (port == 5U && (pin == 0U || pin > 8U)) ||
        ATE430_ResultPinReserved(port, pin) != 0U ||
        (port == g_ate_diag.trigger.port_index && pin == g_ate_diag.trigger.pin_index))
    {
        return 0U;
    }
    return 1U;
}

void ATE430_StageTimerStart(void)
{
    /* 调用方已恢复HSI8/48、APB1=/1。TIM3与被测外设事件独立，
     * 16位1MHz计数仅用于不超过60ms的单段等待。 */
    RCC->APBENR1 |= RCC_APBENR1_TIM3EN;
    (void)RCC->APBENR1;
    TIM3->CR1 = 0UL;
    TIM3->DIER = 0UL;
    TIM3->PSC = SystemCoreClock / 1000000UL - 1UL;
    TIM3->ARR = 0xFFFFUL;
    TIM3->CNT = 0UL;
    TIM3->EGR = TIM_EGR_UG;
    TIM3->SR = 0UL;
    TIM3->CR1 = TIM_CR1_CEN | TIM_CR1_URS;
}

uint8_t ATE430_StageExpired(uint16_t start, uint32_t us, uint32_t *polls)
{
    if ((uint16_t)((uint16_t)TIM3->CNT - start) >= us || *polls == 0UL)
    {
        return 1U;
    }
    (*polls)--;
    return 0U;
}

uint8_t ATE430_StageWait(volatile const uint32_t *reg, uint32_t mask,
                        uint32_t value, uint32_t us, uint8_t error)
{
    uint16_t start = (uint16_t)TIM3->CNT;
    uint32_t polls = ATE430_CLOCK_POLL_LIMIT;
    while ((*reg & mask) != value)
    {
        if (ATE430_StageExpired(start, us, &polls) != 0U)
        {
            return ATE430_StageFail(error);
        }
    }
    return 1U;
}

uint8_t ATE430_StageDispatch(uint8_t command)
{
    uint8_t passed;
    if (command != 0x09U && command != 0x0EU && command != 0x0FU && command != 0x12U &&
        command != 0x14U && command != 0x16U && command != 0x18U && command != 0x19U && command != 0x17U)
    {
        return 0U;
    }
    g_ate_diag.stage = ATE_STAGE_PARAMETERS;
    ATE_PlatformSetStatus(ATE_STATUS_BUSY);
    if (command == 0x09U || command == 0x12U)
    {
        /* 保留旧09/12参数组织；测频仍由统一18执行体完成，不发布最终HH。 */
        passed = ATE430_ClockLegacy(command);
    }
    else if (command == 0x0FU)
    {
        passed = ATE430_HsiStartupRun();
    }
    else if (command == 0x0EU)
    {
        /* 正常扫压持续输出PVDO状态，不返回，也不发布通用PASS。 */
        passed = ATE430_PvdRun();
    }
    else if (command == 0x17U)
    {
        /* 五参数连续更新，由ATE测模拟电压；正常保持输出，不发布HH。 */
        passed = ATE430_DacRun();
    }
    else if (command == 0x19U)
    {
        /* 正常保持硬件OUT并接收下一组选路；只在失败时返回，不发HH。 */
        passed = ATE430_CompRun();
    }
    else if (command == 0x14U)
    {
        passed = ATE430_ExtiRun();
    }
    else if (command == 0x16U)
    {
        passed = ATE430_LptimRun();
    }
    else
    {
        /* 正常连续输出不返回；错误才回到公共FAIL保持现场。 */
        passed = ATE430_ClockCheck();
    }
    if (passed != 0U && (ATE430_DiagRead() & 0xFFUL) == 0UL)
    {
        g_ate_diag.error = ATE_ERROR_NONE;
        ATE_PlatformSetStatus(ATE_STATUS_PASS);
    }
    else
    {
        g_ate_diag.error = ATE_ERROR_CLOCK_CONFIG;
        ATE_PlatformSetStatus(ATE_STATUS_FAIL);
    }
    return 1U;
}
