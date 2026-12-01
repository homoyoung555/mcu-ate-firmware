# PLL-CHECK-001：PLL稳态频率与锁定读回

2026-11-02机台反馈更新：用户明确“频率全部通过”。当前实际执行的频率类测试按用户报告登记整体通过；下文“未机台实测/待验证”是该反馈之前的历史状态。关联本地入口为SWD_CLOCK_PROD_V01_00_20261029及SWD_RCC_DIV_V01_00_20261030，记录见`PCD102/99_过程记录/频率测试通过记录_20261102.txt`。用户未逐项给出频点/CP外灌或FT晶体分支/温压/site/最终机台文件哈希，不补造逐PAT测量或全分支验收；不将本反馈扩大到Trim、HSI启动首周期、LSI连续异常或其他外设。方法卡draft与未冻结接口状态保持，保留已通过的引脚/TS/连接基线。

2026-10-29量产入口更新：用户要求照PT104示例、时间优先。PCD102当前14份时钟PAT统一见[量产写法V01_00](PCD102-SWD-CLOCK-PROD-V01_00.md)，并遵循[量产SWD规则](SWD-PRODUCTION-001.md)。旧五个独立调试包已归档；下文其旧实现、地址和额外校验为历史记录，不作为当前量产默认。输出目标/分频及用户确认组合保持，新的短流程未机台实测。

标准ID：PLL-CHECK-001
方法版本：0.1.0
状态：draft
更新日期：2026-10-29
用户确认依据：用户在五组明确算式、PA8/128及192MHz Boost的确认项中回答“按这5组做”。这些产品参数已确认；PLLRDY持续观测窗口/全温压时序没有因此全部冻结。

## 目的和分工

SWD配置PLL及MCO，比较内部配置和锁定标志；ATE提供HSE输入、测量输出并判频率合格。HSI16 Trim加载及电源控制读改写由SWD启动SRAM短程序完成，不需要独立Flash固件。集合固件备选仍按CLOCK-CHECK-001统一入口，不改变发送协议；本次交付的是五份独立SWD PAT。

本项是PLL功能测频，区别于FBIST的PLL VREGA Trim、charge pump、VCO控制电压等模拟专项，不纳入已排除项目。

## 已确认PCD102组合

| 实际源与计算 | PLL输出MHz | 模式 | PA8输出Hz |
| --- | --- | --- | --- |
| HSI8 /2 ×10 | 40 | Normal | 312500 |
| HSI8 ×3 | 24 | Normal | 187500 |
| HSI16 ×12 | 192 | Boost | 1500000 |
| HSE15 ×2 | 30 | Normal | 234375 |
| HSE12 ×16 | 192 | Boost | 1500000 |

均PA8/AF0/MCO2/128。HSI4不是新的HSI档，使用HSI8及PLL预分频/2。192MHz是已确认的Boost测试点，不等于额定规格承诺。本批按CP3阶段外灌HSE、BYPASS=1；不把它视为FT晶体PLL模式也已覆盖。

## 实施顺序

1. 每份独立上电，从默认HSI8执行当前已验证的SWD连接基线，CPU停核；HSI16组先完整执行当前HSI16 CPU自动加载Trim前缀。
2. 保持SW/SWS为HSI，关MCO、关PLL/HSE并比较PLLON/PLLRDY清零。
3. 开PWR门控，CPU读改写PWR_CR1，仅修改MR_VSEL bit16；192MHz置1，其他组清0，保留其他电源位。读回并核对PWR_SR.MR_RDY；后者不是模拟电压实测证明。
4. 外部组在HSE关闭态配置BYP，启动HSE后按原参考656us等待并检查HSERDY，才允许启动PLL。
5. PLL关闭态配置PLLCFGR1，再开PLL。原PT104 PLL等待656us，不能替换成HAL最大超时。
6. 当前工程默认在MCO输出前三次、输出后一次比较PLLRDY，任一为0使本项JUDGE失败；这是四次离散读取，不是整个ATE测量窗口连续监测，未宣称可检出采样间瞬时掉锁。
7. MCO2输出PLL/128，CPU最终HALT且仍以HSI为SYSCLK，由ATE按Target及本阶段限值测频。

不自动重试、切源或重Trim。固定PAT若机台FAIL后继续执行向量，后续输出不能作为有效PASS。PAT配置PASS、PLLRDY置位及ATE模拟频率PASS分别记录。

## 芯片字段与短程序

当前寄存器表及SDK采用PLLCFGR1=0x40021024，PREDIV[17:16]编码/1、/2、/4、/8；MUL[5:2]=倍数减2；SRC bit0=HSI/HSE。五组值依次0x10020、0x4、0x28、0x1、0x39。RCC_CR PLLON/RDY bits24/25，MCO2设置CFGR1=0xE4000000。

PWR_CR1=0x40007000，MR_VSEL bit16；PWR_SR=0x40007010，MR_RDY bit23。原表R38的x4编码有重复笔误，交叉核对SDK完整常量及用户PT104示例；不混用RM旧PLL页5位MUL/POSTDIV字段。

HSI8沿上电加载，不搬运UID8。HSI16 CPU读0x1FFF1A84低16位并合并FS=1，保留当前HSI包原指令。原Trim程序使用0x20000000..0x20000023，PWR读改写程序另在0x20000040..0x20000063，避免原地覆盖前一指令区。修改核心工作寄存器，不与需保留SRAM现场的集合固件连用；无栈访问，不编程Flash/NM/OTP。

## 来源、判限及边界

- `PCD102 CP 测试SPEC.xlsx`，CP3 pattern R8：五组与反复观察ready意图；其中“保证48/32MHz”等备注与算式不一致，用户已选择按明确算式的实际输出执行。
- CP3 MCU具体测试item 说明 R39：PLL ±0.5%，由ATE执行；LIMITS.txt仅换算各PA8上下界，不自动套用HSI容差，不擅自冻结ATE含边界规则。
- 用户`D:/Codex/TEMP/pattern.xlsx`，PT104_PLL_HSE_X4及各HSI PLL块：PLL WAIT为656us；HSI16 CPU程序R822..832。代码风格/字段适配不改变原连接/ACK相位/TS。
- 430寄存器表RCC R35..40、PWR R8/R30/R33，SDK py32f430xc.h及py32f430_hal_rcc.h，源哈希见包内SOURCE_HASHES.json。

当前656us/四次读回/CPU辅助1000us属于可追溯参考和工程实现，未据此宣称430全温压锁定时间已验证。ATE外部稳定等待和测量窗口另计；若需覆盖整个窗口的PLLRDY持续状态，应另行确定采样/观测方案，不能把四次比较写作连续覆盖。

## 产品实现与验证

包：`D:/Codex/KEIL/PCD102/05_SWD调试/SWD_PLL_V01_00_20261029`及同名ZIP。

| PAT | 名义时间ms（TS2=2us） |
| --- | --- |
| PCD102_PLL_HSI4_X10_PA8 | 54.334 |
| PCD102_PLL_HSI8_X3_PA8 | 54.334 |
| PCD102_PLL_HSI16_X12_PA8 | 75.034 |
| PCD102_PLL_HSE15_X2_PA8 | 56.556 |
| PCD102_PLL_HSE12_X16_PA8 | 56.556 |

实际向量位流/字段/数学关系/顺序检查通过；45组真实注入机器码Cortex-M33模型通过，变化UID及原PWR值，确认两段程序分址及仅预期写、无栈写。README按实际RPT展开列向量和时间，不含机台调用/上下电/测量窗口。未运行ATE编译器，尚未机台实测，模型不证明模拟PLL频率/锁定或供电电压。

## 修订

- 0.1.0（2026-10-29）：登记用户确认五组、PA8/128及192MHz Boost，生成CP外灌PLL五PAT并记录主机证据；观测窗口和硬件验证保持明确边界。
