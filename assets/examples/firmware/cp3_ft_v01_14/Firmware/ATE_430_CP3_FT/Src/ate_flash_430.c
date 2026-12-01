#include "ate_board_430.h"
#include "ate_cp1_430.h"

#define TEST_SECTOR 0x0803E000UL
#define SECTOR_WORDS 2048UL
#define PAGE_WORDS 64UL
#define FLASH_BUSY (FLASH_SR_BSY0 | FLASH_SR_BSY1)
#define FLASH_ERRORS (FLASH_SR_WRPERR | FLASH_SR_RDERR | FLASH_SR_VRPRGERR | \
                      FLASH_SR_VRERSERR | FLASH_SR_OPTWERR | FLASH_SR_OPTVERR)
#define OPERATION_POLLS 10000000UL

/* 与用户指定Flash_V01_02_release的DATA保持逐字一致，见flash_data_430.inc。
 * 逻辑序列512B；430每页256B，因此连续两页分别使用表的前/后半部。 */
static const uint32_t flash_data[128] =
{
#include "flash_data_430.inc"
};
static uint32_t rww_expected[128]; /* 不占用1KB启动栈。 */
static uint32_t rww_index;

static uint8_t finish_operation(uint8_t rww)
{
    uint32_t remaining = OPERATION_POLLS;
    uint32_t samples = 0UL;

    while ((FLASH->SR & FLASH_BUSY) != 0UL)
    {
        if (rww != 0U && (FLASH->SR & FLASH_SR_BSY1) != 0UL)
        {
            uint32_t actual = ((volatile const uint32_t *)flash_data)[rww_index];
            __DSB(); /* Bank0读取必须真正完成，再观察同一次Bank1忙。 */
            if (actual != rww_expected[rww_index])
            {
                ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
                return 0U;
            }
            if ((FLASH->SR & FLASH_SR_BSY1) != 0UL)
            {
                samples++;
            }
            rww_index = (rww_index + 1UL) & 127UL;
        }
        if (remaining-- == 0UL)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_TIMEOUT);
            return 0U;
        }
    }
    if ((FLASH->SR & FLASH_ERRORS) != 0UL || (FLASH->SR & FLASH_SR_EOP) == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_HARDWARE);
        return 0U;
    }
    FLASH->SR = FLASH_SR_EOP;
    if (rww != 0U && samples == 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_COVERAGE);
        return 0U;
    }
    return 1U;
}

static uint8_t check_sector(uint8_t erased)
{
    uint32_t i;
    volatile const uint32_t *memory = (volatile const uint32_t *)TEST_SECTOR;

    for (i = 0UL; i < SECTOR_WORDS; i++)
    {
        uint32_t expected = erased != 0U ? 0xFFFFFFFFUL : flash_data[i & 127UL];
        if (memory[i] != expected)
        {
            ATE430_DiagFail(ATE_DIAG_ERROR_MISMATCH);
            return 0U;
        }
    }
    return 1U;
}

uint8_t ATE430_Cp1Flash(uint8_t rww, uint8_t condition)
{
    uint32_t page;
    uint32_t i;
    uint8_t passed = 0U;

    ATE430_DiagMark(rww != 0U ? ATE_DIAG_TEST_FLASH_RWW : ATE_DIAG_TEST_FLASH_HF,
                    condition, ATE_DIAG_STAGE_PARAMETERS);
    if ((rww == 0U && condition != 1U && condition != 2U) ||
        (rww != 0U && condition != 0U))
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_PARAMETER);
        return 0U;
    }
    if (ATE430_Cp1Clock(rww != 0U ? 144UL : (condition == 1U ? 160UL : 192UL),
                        condition == 2U ? 1U : 0U) == 0U)
    {
        return 0U;
    }
    CACHE->ICCTRL &= ~ICACHE_CTRL_CACHEEN;
    __DSB();
    __ISB();
    if ((CACHE->ICCTRL & ICACHE_CTRL_CACHEEN) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }
    for (i = 0UL; i < 128UL; i++)
    {
        rww_expected[i] = ((volatile const uint32_t *)flash_data)[i];
    }
    rww_index = 0UL;
    NVIC_DisableIRQ(FLASH_IRQn); /* EOPIE是控制器流程要求，NVIC不进入中断。 */
    if (ATE430_WaitRegister(&FLASH->SR, FLASH_BUSY, 0UL, OPERATION_POLLS,
                            ATE_DIAG_STAGE_CONFIG, ATE_DIAG_ERROR_TIMEOUT) == 0U)
    {
        return 0U;
    }
    FLASH->KEYR = FLASH_KEY1;
    FLASH->KEYR = FLASH_KEY2;
    if ((FLASH->CR & FLASH_CR_LOCK) != 0UL)
    {
        ATE430_DiagFail(ATE_DIAG_ERROR_RESOURCE);
        return 0U;
    }
    FLASH->SR = FLASH_ERRORS | FLASH_SR_EOP; /* W1C只写已知标志，不读改写。 */
    ATE430_DiagStage(ATE_DIAG_STAGE_FLASH_ERASE);
    FLASH->CR |= FLASH_CR_SER | FLASH_CR_EOPIE;
    *(volatile uint32_t *)TEST_SECTOR = 0xFFFFFFFFUL;
    __DSB();
    if (finish_operation(rww) == 0U)
    {
        goto cleanup;
    }
    FLASH->CR &= ~FLASH_CR_SER;
    ATE430_DiagStage(ATE_DIAG_STAGE_FLASH_FF);
    if (check_sector(1U) == 0U)
    {
        goto cleanup;
    }
    for (page = 0UL; page < SECTOR_WORDS / PAGE_WORDS; page++)
    {
        volatile uint32_t *destination = (volatile uint32_t *)(TEST_SECTOR + page * 256UL);
        ATE430_DiagStage(ATE_DIAG_STAGE_FLASH_PROGRAM);
        FLASH->CR |= FLASH_CR_PG;
        for (i = 0UL; i < PAGE_WORDS - 1UL; i++)
        {
            destination[i] = flash_data[(page * PAGE_WORDS + i) & 127UL];
        }
        /* 430原厂流程：前63字→PGSTRT→最后一字，不能照搬旧产品512B页。 */
        FLASH->CR |= FLASH_CR_PGSTRT;
        if (ATE430_WaitRegister(&FLASH->CR, FLASH_CR_PGSTRT, FLASH_CR_PGSTRT,
                                OPERATION_POLLS, ATE_DIAG_STAGE_FLASH_PROGRAM,
                                ATE_DIAG_ERROR_SYNC_TIMEOUT) == 0U)
        {
            goto cleanup;
        }
        destination[63] = flash_data[(page * PAGE_WORDS + 63UL) & 127UL];
        __DSB();
        if (finish_operation(rww) == 0U)
        {
            goto cleanup;
        }
        FLASH->CR &= ~(FLASH_CR_PG | FLASH_CR_PGSTRT);
    }
    ATE430_DiagStage(ATE_DIAG_STAGE_FLASH_COMPARE);
    passed = check_sector(0U);

cleanup:
    /* 控制器仍忙时不再改模式；保留首错和最后阶段，不重试。 */
    if ((FLASH->SR & FLASH_BUSY) == 0UL)
    {
        FLASH->CR &= ~(FLASH_CR_SER | FLASH_CR_PG | FLASH_CR_PGSTRT | FLASH_CR_EOPIE);
        FLASH->CR |= FLASH_CR_LOCK;
    }
    return passed;
}
