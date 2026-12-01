# LSE-CHECK-001：LSE稳态频率检查

2026-11-02机台反馈更新：用户明确“频率全部通过”。当前实际执行的频率类测试按用户报告登记整体通过；下文“未机台实测/待验证”是该反馈之前的历史状态。关联本地入口为SWD_CLOCK_PROD_V01_00_20261029及SWD_RCC_DIV_V01_00_20261030，记录见`PCD102/99_过程记录/频率测试通过记录_20261102.txt`。用户未逐项给出频点/CP外灌或FT晶体分支/温压/site/最终机台文件哈希，不补造逐PAT测量或全分支验收；不将本反馈扩大到Trim、HSI启动首周期、LSI连续异常或其他外设。方法卡draft与未冻结接口状态保持，保留已通过的引脚/TS/连接基线。

2026-10-29量产入口更新：用户要求照PT104示例、时间优先。PCD102当前14份时钟PAT统一见[量产写法V01_00](PCD102-SWD-CLOCK-PROD-V01_00.md)，并遵循[量产SWD规则](SWD-PRODUCTION-001.md)。旧五个独立调试包已归档；下文其旧实现、地址和额外校验为历史记录，不作为当前量产默认。输出目标/分频及用户确认组合保持，新的短流程未机台实测。

标准ID：LSE-CHECK-001
方法版本：0.1.1
状态：draft
更新日期：2026-10-29
用户已确认：PCD102 LSE保留CP外灌、FT晶振两份SWD PAT；LSI/LSE不分频，从PA8直接输出。未确认的验收限值/晶体等待充分性不因局部确认而升级。

## 目的与职责

SWD配置并核对LSE/硬件MCO输出，ATE提供外灌或连接晶体，测量稳态频率并判限。CPU辅助读改写寄存器属于SWD配置路径的短程序，不需要单独Flash固件。固件备选的稳态输出仍属于CLOCK-CHECK-001统一入口，本包不代表该集合分支已实现。

不包括LSE Ibias Trim、功耗、驱动能力扫描或起振时间专项；不使用LSI逐周期±20%代替稳态精度判限。

## 来源及产品映射

- 用户`D:/Codex/TEMP/pattern.xlsx`，Sheet1 R757..767（PT104_LSE_BYPASS）、R769..779（PT104_LSE），两种BYP及DRV=11参考；旧GPIO地址不能沿用到430。
- `PCD102 寄存器列表.xlsx` RCC R19..20：MCO2PRE=0不分频、MCO2SEL=6为LSE；R239..253：RDYSEL、LSI Trim、LSEON/RDY/BYP/DRV，BYP仅在ON=0且RDY=0时允许更改。
- `pcd102_iomux_v1.7.4.xlsx` IOMUX R61/R64：PD10 OSC32_OUT、PD13 OSC32_IN；PA8 AF0 MCO2沿当前已验证基线。
- CP SPEC `CP3 MCU具体测试item 说明!R38`要求SWD配置、PA8输出，H38列5MHz；用户本轮明确32K原频输出，本版按32.768kHz构建，不把5MHz条件混入默认，也不宣称该条件已覆盖。
- 原厂HAL配置`01_TemplateLibrary/Templates/temp/Inc/py32f430_hal_conf.h:152`，LSE_STARTUP_TIMEOUT=5000ms是最大轮询超时；旧V01_00误用成PAT固定等待，用户明确否定后V01_01撤销。此常量不作为本PAT时序依据。

## 流程

1. 独立上电，保持CPU SYSCLK为HSI8MHz；原生SWD采用PE5/PE3、TS2=2us，释放NRST。
2. 完整保留已验证DS基线后，关闭MCO，开PWR门控，以CPU读改写PWR_CR1置DBP并比较。
3. 确认BDRST=0，不复位备份域；读改写清LSEON，等待后比较ON/RDY都为0。
4. 在关闭态设置LSEBYP，CP=1、FT=0；两份其他配置及等待相同。恢复用户PT104两份示例的RDYSEL=11（不计稳定时间，直接输出），DRV=11亦沿该示例，不自行增加正常ready计数或固定起振等待。
5. 置LSEON并比较ON/BYP/DRV/RDYSEL；失败使本项失败，不自动重试或改源。RDYSEL=11路径不把LSERDY比较当成晶体实际起振/稳定证据。
6. PA8/MCO2不分频，CFGR1=0x06000000，核对后CPU保持HALT、MCO持续输出。ATE按32768Hz Target及本阶段限值测量。

CP在PD13提供外部32.768kHz，FT在PD13/PD10接晶体及匹配网络。实际连接、模拟电平及晶体匹配需机台/硬件验证。不得把振荡器端配置为推挽驱动。

## 参数与保护

当前实现用SRAM 0x20000000..0x20000023（0x14未用）运行无栈读改写：`value=(old & ~clear)|set`；改核心工作寄存器，不能接在需保留SRAM现场的固件后使用。BDCR仅修改LSEON/BYP/DRV/RDYSEL，保留LSI Trim及RTC等其他字段，不编程Flash/NM/OTP。

HELPER_WAIT_US=1000用于CPU辅助执行，关闭LSE的等待覆盖6个32.768kHz周期；不额外添加晶体起振等待，测量前稳定等待/窗口由ATE控制，须结合实际晶体/温压验证。配置JUDGE通过不能代替ATE测频。固定PAT不动态轮询，若ATE失败后继续执行向量，后续输出不能当成有效PASS。频率限值仍待本阶段确定，不套用HSI容差。

## 实现与验证

当前包：`D:/Codex/KEIL/PCD102/05_SWD调试/SWD_LSE_V01_01_20261029`及同名ZIP；PAT为PCD102_LSE_BYPASS_PA8、PCD102_LSE_XTAL_PA8。旧含5秒等待V01_00归档到90_历史版本/SWD，不再使用。

两份实际位流解码通过，配置差异仅BYP及对应比较/Parity；30组实际机器码M33模型通过，覆盖不同Trim/备份域值及无栈访问。每份名义39880向量，TS2=2us时约79.76ms，是配置/CPU辅助执行时长，不包含ATE调用开销及测量窗口。未使用ATE编译器，未机台实测，模型不证明晶体起振或模拟指标。

## 修订

- 0.1.1（2026-10-29）：用户明确否定5秒固定等待；纠正HAL超时上限与PAT时序混用，恢复PT104 RDYSEL=11，无额外起振等待，ATE负责稳定等待与实测。V01_01重建回归。

- 0.1.0（2026-10-29）：记录用户确认CP/FT两模式、PA8不分频及首版SWD实现/模型证据，保留限值和晶体验证待办。
