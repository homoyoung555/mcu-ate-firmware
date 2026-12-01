#include "ate_bkp_430.h"
#include "ate_diag_430.h"

#ifndef ATE430_HOST_TEST
#include "py32f4xx.h"
#else
#include "bkp_host_430.h"
#endif

static volatile uint32_t *const backup_words[5] =
{
    &RTC->BKPDR0, &RTC->BKPDR1, &RTC->BKPDR2, &RTC->BKPDR3, &RTC->BKPDR4
};

static uint32_t read_register(volatile uint32_t *reg)
{
#ifdef ATE430_HOST_TEST
    return ATE430_BkpHostRead(reg);
#else
    /* 原厂HAL说明CRH/CRL需读两次；独立读回控制/同步状态，不用BKP数据反证访问。 */
    if (reg == &RTC->CRL || reg == &RTC->CRH)
    {
        (void)*reg;
    }
    return *reg;
#endif
}

static void write_register(volatile uint32_t *reg, uint32_t value)
{
#ifdef ATE430_HOST_TEST
    ATE430_BkpHostWrite(reg, value);
#else
    *reg = value;
    __DSB();
#endif
}

static uint8_t wait_bits(volatile uint32_t *reg, uint32_t mask,
                         uint32_t expected, uint8_t stage, uint8_t error)
{
    uint32_t remaining = ATE430_BKP_POLL_LIMIT;

    ATE430_DiagStage(stage);
    while ((read_register(reg) & mask) != expected)
    {
        if (remaining == 0UL)
        {
            ATE430_DiagFail(error);
            return 0U;
        }
        remaining--;
    }
    return 1U;
}

static uint8_t open_backup_access(void)
{
    write_register(&RCC->APBENR4, read_register(&RCC->APBENR4) | RCC_APBENR4_PWREN);
    if (wait_bits(&RCC->APBENR4, RCC_APBENR4_PWREN, RCC_APBENR4_PWREN,
                  ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&PWR->CR1, read_register(&PWR->CR1) | PWR_CR1_DBP);
    return wait_bits(&PWR->CR1, PWR_CR1_DBP, PWR_CR1_DBP,
                     ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static uint8_t reset_backup_domain(void)
{
    /* BDRST只复位备份域。读回置位并DSB提交后再释放，不做CPU复位。
     * 准备阶段为建立LSI源可先复位一次，与55写后被测复位分别执行。 */
    write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_BDRST);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_BDRST, RCC_BDCR_BDRST,
                  ATE_DIAG_STAGE_OPERATION, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RCC->BDCR, read_register(&RCC->BDCR) & ~RCC_BDCR_BDRST);
    return wait_bits(&RCC->BDCR, RCC_BDCR_BDRST, 0UL,
                     ATE_DIAG_STAGE_OPERATION, ATE_DIAG_ERROR_SYNC_TIMEOUT);
}

static uint8_t establish_rtc_access(void)
{
    uint32_t selection;
    uint32_t value;

    if (open_backup_access() == 0U)
    {
        return 0U;
    }
    selection = read_register(&RCC->BDCR) & RCC_BDCR_RTCSEL;
    if (selection != 0UL && selection != RCC_BDCR_RTCSEL_1)
    {
        /* 保持读分支不能为了改源而隐藏执行BDRST，破坏待比较的数据。 */
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }

    write_register(&RCC->BDCR, read_register(&RCC->BDCR) | RCC_BDCR_LSION);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_LSIRDY, RCC_BDCR_LSIRDY,
                  ATE_DIAG_STAGE_CLOCK_READY, ATE_DIAG_ERROR_CLOCK_TIMEOUT) == 0U)
    {
        return 0U;
    }
    value = read_register(&RCC->BDCR);
    value = (value & ~RCC_BDCR_RTCSEL) | RCC_BDCR_RTCSEL_1 | RCC_BDCR_RTCEN;
    write_register(&RCC->BDCR, value);
    if (wait_bits(&RCC->BDCR, RCC_BDCR_RTCSEL | RCC_BDCR_RTCEN | RCC_BDCR_BDRST,
                  RCC_BDCR_RTCSEL_1 | RCC_BDCR_RTCEN,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }

    /* 屏蔽本项不使用的RTC/TAMPER中断，确保不会进入旧弱异常入口。
     * 本集合一次只执行一项；不与未完成的RTC/IWDG复位续测嵌套。 */
    NVIC_DisableIRQ(RTC_IRQn);
    NVIC_DisableIRQ(RTC_Alarm_IRQn);
    NVIC_DisableIRQ(TAMPER_IRQn);
    if (wait_bits(&RTC->CRL, RTC_CRL_RTOFF, RTC_CRL_RTOFF,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    write_register(&RTC->CRL, read_register(&RTC->CRL) & ~RTC_CRL_RSF);
    if (wait_bits(&RTC->CRL, RTC_CRL_RSF | RTC_CRL_RTOFF,
                  RTC_CRL_RSF | RTC_CRL_RTOFF,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }

    write_register(&RTC->CRH, 0UL);
    write_register(&RTC->TMPCFGR, read_register(&RTC->TMPCFGR) & ~RTC_TMPCFGR_TPE);
    write_register(&RTC->TMPCSR, RTC_TMPCSR_CTE | RTC_TMPCSR_CTI);
    if (wait_bits(&RTC->CRH, RTC_CRH_SECIE | RTC_CRH_ALRIE | RTC_CRH_OWIE, 0UL,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U ||
        wait_bits(&RTC->TMPCFGR, RTC_TMPCFGR_TPE, 0UL,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U ||
        wait_bits(&RTC->TMPCSR, RTC_TMPCSR_TPIE | RTC_TMPCSR_TEF | RTC_TMPCSR_TIF, 0UL,
                  ATE_DIAG_STAGE_SYNC, ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
    {
        return 0U;
    }
    return 1U;
}

static uint8_t compare_words(uint32_t expected, uint8_t stage)
{
    uint8_t index;

    ATE430_DiagStage(stage);
    for (index = 0U; index < 5U; index++)
    {
        if (read_register(backup_words[index]) != expected)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
            return 0U;
        }
    }
    return 1U;
}

uint8_t ATE430_BkpRun(uint8_t mode)
{
    uint8_t index;
    uint32_t pattern;

    if (mode < 1U || mode > 3U)
    {
        ATE430_DiagMark(ATE_DIAG_TEST_BKP, 0U, ATE_DIAG_STAGE_PARAMETERS);
        ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
        return 0U;
    }
    ATE430_DiagMark(ATE_DIAG_TEST_BKP, mode, ATE_DIAG_STAGE_CONFIG);
    if ((ATE430_DiagRead() & 0xFFUL) != ATE_DIAG_ERROR_NONE)
    {
        return 0U;
    }

    if (mode != 2U)
    {
        if (open_backup_access() == 0U || reset_backup_domain() == 0U)
        {
            return 0U;
        }
    }
    if (establish_rtc_access() == 0U)
    {
        return 0U;
    }
    if (mode == 2U)
    {
        /* 不复位、不写BKP数据，只读原保持图形。 */
        return compare_words(0x5555AAAAUL, ATE_DIAG_STAGE_OPERATION);
    }

    pattern = (mode == 3U) ? 0x55555555UL : 0x5555AAAAUL;
    ATE430_DiagStage(ATE_DIAG_STAGE_OPERATION);
    for (index = 0U; index < 5U; index++)
    {
        write_register(backup_words[index], pattern);
    }
    if (compare_words(pattern, ATE_DIAG_STAGE_OPERATION) == 0U)
    {
        return 0U;
    }
    if (mode == 1U)
    {
        return 1U;
    }

    /* 03：被测BDRST在55全部写读成功后才触发。之后绝不软件写零/重写BKP。 */
    if (reset_backup_domain() == 0U || establish_rtc_access() == 0U)
    {
        return 0U;
    }
    return compare_words(0UL, ATE_DIAG_STAGE_RESTORE);
}
