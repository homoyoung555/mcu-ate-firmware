#ifndef RTC_HOST_430_H
#define RTC_HOST_430_H

#include <stdint.h>

typedef struct
{
    volatile uint32_t CR, CFGR1, APBENR1, APBENR4, AHBENR2, BDCR, CCIPR2;
} RtcHostRcc;
typedef struct { volatile uint32_t CR1; } RtcHostPwr;
typedef struct
{
    volatile uint32_t CRH, CRL, PRLH, PRLL, CNTH, CNTL, ALRH, ALRL, TMPCFGR, TMPCSR;
} RtcHostRtc;
typedef struct { volatile uint32_t MODER, PUPDR; } RtcHostGpio;
typedef struct { volatile uint32_t CR1, DIER, PSC, ARR, CNT, EGR, SR; } RtcHostTimer;

extern RtcHostRcc rtc_rcc;
extern RtcHostPwr rtc_pwr;
extern RtcHostRtc rtc_peripheral;
extern RtcHostGpio rtc_gpio_d, rtc_gpio_f;
extern RtcHostTimer rtc_timer;
extern uint32_t SystemCoreClock;
#define RCC (&rtc_rcc)
#define PWR (&rtc_pwr)
#define RTC (&rtc_peripheral)
#define GPIOD (&rtc_gpio_d)
#define GPIOF (&rtc_gpio_f)
#define TIM3 (&rtc_timer)

#define RCC_APBENR4_PWREN (1UL << 9)
#define PWR_CR1_DBP (1UL << 8)
#define RCC_BDCR_RTCSEL (3UL << 8)
#define RCC_BDCR_RTCSEL_0 (1UL << 8)
#define RCC_BDCR_RTCSEL_1 (2UL << 8)
#define RCC_BDCR_RTCEN (1UL << 15)
#define RCC_BDCR_BDRST (1UL << 16)
#define RCC_BDCR_LSION (1UL << 26)
#define RCC_BDCR_LSIRDY (1UL << 27)
#define RCC_BDCR_LSEON 1UL
#define RCC_BDCR_LSERDY 2UL
#define RCC_BDCR_LSEBYP 4UL
#define RCC_BDCR_LSE_RDYSEL (3UL << 28)
#define RCC_CR_HSEON (1UL << 16)
#define RCC_CR_HSERDY (1UL << 17)
#define RCC_CR_HSEBYP (1UL << 18)
#define RCC_CCIPR2_RTC_HSEDIV_SEL (3UL << 22)
#define RCC_CCIPR2_RTC_HSEDIV_SEL_0 (1UL << 22)
#define RCC_CFGR1_SWS (3UL << 4)
#define RCC_CFGR1_SWS_HSISYS 0UL
#define RCC_CFGR1_HPRE (15UL << 8)
#define RCC_CFGR1_PPRE1 (7UL << 12)
#define RCC_AHBENR2_GPIODEN (1UL << 3)
#define RCC_AHBENR2_GPIOFEN (1UL << 5)
#define RCC_APBENR1_TIM3EN (1UL << 1)
#define RTC_CRL_SECF 1UL
#define RTC_CRL_ALRF 2UL
#define RTC_CRL_OWF 4UL
#define RTC_CRL_RSF 8UL
#define RTC_CRL_CNF 16UL
#define RTC_CRL_RTOFF 32UL
#define RTC_TMPCSR_CTE 1UL
#define RTC_TMPCSR_CTI 2UL
#define RTC_TMPCSR_TPIE 4UL
#define RTC_TMPCSR_TEF (1UL << 8)
#define RTC_TMPCSR_TIF (1UL << 9)
#define RTC_IRQn 3
#define RTC_Alarm_IRQn 58
#define TAMPER_IRQn 2
#define TIM_CR1_CEN 1UL
#define TIM_CR1_URS 4UL
#define TIM_EGR_UG 1UL

uint32_t ATE430_RtcHostRead(volatile uint32_t *reg);
void ATE430_RtcHostWrite(volatile uint32_t *reg, uint32_t value);
uint32_t ATE430_RtcHostPrimask(void);
void ATE430_RtcHostDisableIRQ(int irq);
void ATE430_RtcHostEnableIRQ(int irq);
void ATE430_RtcHostClearPending(int irq);
void ATE430_RtcHostPriority(int irq, uint32_t priority);
#define __get_PRIMASK() ATE430_RtcHostPrimask()
#define NVIC_DisableIRQ(irq) ATE430_RtcHostDisableIRQ(irq)
#define NVIC_EnableIRQ(irq) ATE430_RtcHostEnableIRQ(irq)
#define NVIC_ClearPendingIRQ(irq) ATE430_RtcHostClearPending(irq)
#define NVIC_SetPriority(irq, priority) ATE430_RtcHostPriority(irq, priority)

#endif
