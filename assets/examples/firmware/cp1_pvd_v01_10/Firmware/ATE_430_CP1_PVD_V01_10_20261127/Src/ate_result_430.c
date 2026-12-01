#include "ate_result_430.h"
#include "ate_diag_430.h"

#ifndef ATE430_HOST_TEST
#include "py32f4xx.h"
#else
/* 主机只替代寄存器/CPU屏障，结果路径仍编译本源文件。 */
#include "result_host_430.h"
#endif

/* 编译目标确定端口，不从ATE发送参数生成任意寄存器指针。 */
#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD89 || ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
#define ATE430_RESULT_GPIO       GPIOD
#define ATE430_RESULT_GPIO_CLOCK RCC_AHBENR2_GPIODEN
#else
#define ATE430_RESULT_GPIO       GPIOE
#define ATE430_RESULT_GPIO_CLOCK RCC_AHBENR2_GPIOEEN
#endif

uint8_t ATE430_ResultTriggerAllowed(uint8_t port_index, uint8_t pin_index)
{
#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
    /* 本CP1目标固定PD10，不接受FT将发送脚指向FBIST或PC1。 */
    return (port_index == 3U && pin_index == 10U) ? 1U : 0U;
#elif ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD89
    /* CP结果脚不得同时作触发脚；固件测试与FBIST测试分开执行。 */
    return (port_index == 3U && (pin_index == 8U || pin_index == 9U)) ? 0U : 1U;
#else
    if (port_index != 4U)
    {
        return 1U;
    }

    if (pin_index == 3U)
    {
        return 0U;
    }

#if ATE430_RESULT_ROUTE == ATE430_RESULT_FT_PE5
    return (pin_index != 5U) ? 1U : 0U;
#elif ATE430_RESULT_ROUTE == ATE430_RESULT_FT_PE7
    return (pin_index != 7U) ? 1U : 0U;
#else
    /* 默认诊断目标未指定FT时钟脚，两种候选都避让。
     * CP请明确使用CP_PD89目标，不把默认目标当通用引脚配置。 */
    return (pin_index != 5U && pin_index != 7U) ? 1U : 0U;
#endif
#endif
}

uint8_t ATE430_ResultPinReserved(uint8_t port_index, uint8_t pin_index)
{
#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
    return ((port_index == 3U && pin_index >= 7U && pin_index <= 10U) ||
            (port_index == 2U && pin_index == 1U)) ? 1U : 0U;
#else
    return ATE430_ResultTriggerAllowed(port_index, pin_index) == 0U ? 1U : 0U;
#endif
}

uint8_t ATE430_ResultWakeAllowed(uint8_t port_index, uint8_t pin_index)
{
#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
    /* PC1先作GPIO唤醒输入，检查完成后才输出；PD7..9和发送PD10不能选。 */
    return (port_index == 3U && pin_index >= 7U && pin_index <= 10U) ? 0U : 1U;
#else
    return ATE430_ResultTriggerAllowed(port_index, pin_index);
#endif
}

static void publish(uint8_t iwdg_hardware)
{
#if ATE430_RESULT_ROUTE != ATE430_RESULT_DIAGNOSTIC
#if ATE430_RESULT_ROUTE != ATE430_RESULT_CP_PD10_PC1
    uint32_t low_pin;
    uint32_t pins;
    uint32_t mode_mask;
    uint32_t output_mode;
#endif
    uint32_t saved_mask;
    uint32_t diagnostic;

#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
    /* 两脚跨端口，在最终接管分支分别配置。 */
#elif ATE430_RESULT_ROUTE == ATE430_RESULT_FT_PE5
    pins = (1UL << 3U) | (1UL << 5U);
    mode_mask = (3UL << 6U) | (3UL << 10U);
    output_mode = (1UL << 6U) | (1UL << 10U);
#elif ATE430_RESULT_ROUTE == ATE430_RESULT_FT_PE7
    pins = (1UL << 3U) | (1UL << 7U);
    mode_mask = (3UL << 6U) | (3UL << 14U);
    output_mode = (1UL << 6U) | (1UL << 14U);
#else
    pins = (1UL << 8U) | (1UL << 9U);
    mode_mask = (3UL << 16U) | (3UL << 18U);
    output_mode = (1UL << 16U) | (1UL << 18U);
#endif

    saved_mask = __get_PRIMASK();
    __disable_irq();

    /* 检查与接管置于同一普通中断临界区，只有PP32/EE00可以输出。
     * 无软件错误但仍在运行也不能输出HH，已有首错同样禁止接管。
     * 致命异常不返回，若最终接管中异常仍可能失去读口，见产品说明。 */
    diagnostic = ATE430_DiagRead();
    if ((diagnostic & 0xFFFFUL) != ((uint32_t)ATE_DIAG_STAGE_COMPLETE << 8U) ||
        (iwdg_hardware != 0U && diagnostic != 0x15033200UL))
    {
        __set_PRIMASK(saved_mask);
        return;
    }

#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD10_PC1
    /* 普通字节接收已完成帧尾保护；LSI的A5末位为高，仍须等真实回低。
     * ATE在最终帧结束即撤去强驱，结果检查完成后直接接管，无长空转。
     * GPIO唤醒的PC1刺激也必须在结果比较前释放，不能继续H/L循环。 */
    RCC->AHBENR2 |= RCC_AHBENR2_GPIODEN | RCC_AHBENR2_GPIOCEN;
    (void)RCC->AHBENR2;
    {
        uint32_t polls = 1000000UL;
        while ((GPIOD->IDR & (1UL << 10U)) != 0UL)
        {
            if (polls-- == 0UL)
            {
                ATE430_DiagFail(ATE_DIAG_ERROR_SYNC_TIMEOUT);
                __set_PRIMASK(saved_mask);
                return;
            }
        }
    }

    /* 跨端口先预置两个锁存器；PC1先接管，PD10最后接管作为完成标志。 */
    GPIOD->BSRR = iwdg_hardware != 0U ? (1UL << 26U) : (1UL << 10U);
    GPIOC->BSRR = 1UL << 1U;
    GPIOD->OTYPER &= ~(1UL << 10U);
    GPIOC->OTYPER &= ~(1UL << 1U);
    GPIOD->OSPEEDR &= ~(3UL << 20U);
    GPIOC->OSPEEDR &= ~(3UL << 2U);
    GPIOD->PUPDR &= ~(3UL << 20U);
    GPIOC->PUPDR &= ~(3UL << 2U);
    __DSB();
    MODIFY_REG(GPIOC->MODER, 3UL << 2U, 1UL << 2U);
    __DSB();
    MODIFY_REG(GPIOD->MODER, 3UL << 20U, 1UL << 20U);
    __DSB();
    __set_PRIMASK(saved_mask);
#else
    RCC->AHBENR2 |= ATE430_RESULT_GPIO_CLOCK;
    (void)RCC->AHBENR2;

    /* 保持原输入/AF期间先给输出锁存器置高，避免切GPIO后先冒出低脉冲。
     * 不修改AFR或其他IO；此路径用于正常固件测试。 */
    /* IWDG硬件阶段沿用LH：第一结果脚低，第二脚高。普通完成仍HH。
     * 一次BSRR先预置正确锁存值，再接管两脚，不经过通用HH中间态。 */
#if ATE430_RESULT_ROUTE == ATE430_RESULT_CP_PD89
    low_pin = (iwdg_hardware != 0U) ? (1UL << 8U) : 0UL;
#else
    low_pin = (iwdg_hardware != 0U) ? (1UL << 3U) : 0UL;
#endif
    ATE430_RESULT_GPIO->BSRR = (pins & ~low_pin) | (low_pin << 16U);
    ATE430_RESULT_GPIO->OTYPER &= ~pins;
    ATE430_RESULT_GPIO->OSPEEDR &= ~mode_mask;
    ATE430_RESULT_GPIO->PUPDR &= ~mode_mask;
    __DSB();

    /* 两脚同属一个端口，用一次MODER写接管两脚并保持静态HH。
     * ATE须已释放数字强驱；弱下拉裕量/采样条件由ATE接口落实。 */
    ATE430_RESULT_GPIO->MODER = (ATE430_RESULT_GPIO->MODER & ~mode_mask) | output_mode;
    __DSB();
    __set_PRIMASK(saved_mask);
#endif
#else
    (void)iwdg_hardware;
#endif
}

void ATE430_ResultPublishPass(void)
{
    publish(0U);
}

void ATE430_ResultPublishIwdgHardware(void)
{
    publish(1U);
}
