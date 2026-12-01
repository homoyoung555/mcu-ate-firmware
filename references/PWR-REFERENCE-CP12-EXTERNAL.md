# 用户指定CP12集合工程：POWER唤醒复核

审阅日期：2026-10-19。证据类型：工程文件及源码静态审阅；没有修改、编译、烧录或补充硬件验证。用户本次要求是查看这份工程，不是授权照搬全部实现或冻结测试方法。

## 精确参考身份与纠正

用户指定工程：`D:/PRA/PT104/KEIL/temp/Intergration_V01_10_for_cp12/MDK-ARM/Project.uvprojx`。

这是PY32F420xC集合工程，与工作区`D:/Codex/KEIL/HEX/Intergration_V01_10_for_cp12`同名但内容不同。此前“POWER没有集成唤醒”的结论只适用于工作区旧副本和420验证版，不能推广到用户本次指定工程；本工程已经集成Stop1 IO/RTC/IWDG路径及Standby/NRST启动判定。后续讨论这些既有流程以用户指定的精确工程为优先参考，430 FPGA示例作为芯片适配辅助证据。

| 文件 | SHA256 |
| --- | --- |
| 外部MDK-ARM/Project.uvprojx | b5e972dc6fbb731839de793c744d9d1bc0f9c4ad67a49895e1bfc70babf9c683 |
| 外部CASE/POWER.c，11130字节 | ad04669aef8bd3bda7371059247eb4b0a88489b4ec8b74b7ae396f0c6b652bd8 |
| 外部CASE/IWDG.c | e80cb137e22c3a9cb90e3aa89dee08c2628e8a1ed888ce680527f2427a18d6b6 |
| 外部Src/main.c | 7f59e6af86f4cdbfee4f1485d4dea16badd2899425b01413db9ef9ae91ade201 |
| 工作区HEX同名目录CASE/POWER.c，4116字节 | 9c2135b5dfba423fd80f3e31b4d2caa3a8089fb5f396e2a60db2bae681d31349 |

工程实际引用`../CASE/POWER.c`（uvprojx:544..546）、`../CASE/RTC.c`（559..561）、`../CASE/IWDG.c`（569..571）及`../Src/main.c`（399..401）。MDK-ARM下另有空RTC.c，不能当成工程实际RTC实现。

public.h:26定义fun_PWR=13（0x0D）；main.c:69..70调用POWER_TEST。POWER.c:13..20仍按稳压模式、MR电压、PWR模式收三个参数。以下模式值是该参考的既有协议证据，不自动宣布430已实现或所有组合都合法。

## POWER已集成的模式

| PWR模式字节 | 实际路径 | 主要源码定位 |
| --- | --- | --- |
| 1 | Sleep，WFI后死循环，供ATE测流 | POWER.c:50..53 |
| 2 | Stop，WFI后死循环，稳压选择取决于前参数 | POWER.c:55..58 |
| 3 | Standby，意图RSS=0，WFI后死循环 | POWER.c:59..64 |
| 4 | Standby，RSS=1，WFI后死循环 | POWER.c:65..71 |
| 5 | 切换HSI/PLL、PerON全开后Run循环，供测流 | POWER.c:73..114 |
| 6（0x06） | 强制Stop+LPR；PA7下拉输入、EXTI7上升沿事件，PC15睡前置高/返回后置低；SEV/WFE/WFE后PASS | POWER.c:116..144 |
| 7（0x07） | 强制Stop+LPR；LSI→RTC闹钟→EXTI17事件，SEV/WFE/WFE后关闭闹钟并PASS | POWER.c:146..182 |
| 8（0x08） | 软件IWDG，BKPDR0写0x5A5A并回读，清旧复位标志，Stop+LPR等待IWDG复位；睡眠指令返回则FAIL | POWER.c:184..218 |
| 9（0x09） | 清待机/唤醒和旧复位标志，进入Standby；指令返回FAIL；复位后在握手前检查SBF与NRST原因 | POWER.c:220..227，main.c:13及108..129 |

Stop+LPR对应参考意图的Stop1；430实际位组合、模式名与引脚重新核对，不能直接复制420寄存器值。

## 复位后的续测不是孤立函数

main启动顺序为STANDBY_WAKE_CHECK→IWDG_STAGE→start握手（main.c:13..15）。因此预期低功耗复位后会先处理结果，不要求ATE重新发送测试参数。

- Standby：SBF置位且PINRSTF存在，并排除软件/IWDG/WWDG/低功耗/OBL复位标志后PASS，否则FAIL（main.c:112..127）。模式9没有配置普通GPIO唤醒源，这条源码证据是Standby+NRST路径，不能写成Standby GPIO唤醒已覆盖。没有全区SRAM图形写入或保持校验，不能替代独立SRAM固件。
- IWDG：IWDG_STAGE检查IWDGRSTF与BKPDR0魔数0x5A5A，清标记及标志后PASS（IWDG.c:25..42）。它与普通IWDG项目阶段作了区分，属于复位续测，不是WFE后继续执行。44..51还有完全重复的判断块，静态上被前块的死循环挡住，属于清理候选。
- 本次只确认调用链和源码判定存在。该工程各模式ATE是否均执行、实际低功耗电流驻留是否确认、使用哪份HEX及实测覆盖，尚未取得对应ATE/构建证据。

## 迁移前需要收敛的差异

1. IO/RTC模式6、7在WFE返回后直接PASS，未保存并核实本次退出来源；清历史pending、排除无关事件及确认实际入睡的闭环须核对ATE和430实现。PC15置高发生在睡眠指令之前，本身不是已经入睡的证明。IWDG的魔数+复位原因也不独立证明复位前已进入Stop。
2. RTC实际PRLL=1、CNT=0、ALR=164（POWER.c:159..164）。按参考标称LSI 32768Hz和其分频说明，间隔为164×2/32768≈10.01ms，受到LSI误差及起始时序影响；不是注释中的1拍61us，也不是另一条注释的约1秒。不能用注释确定ATE等待，更不能把名义10ms当精确实测延迟。没有设置新的精确时延验收标准。
3. 模式7配置EXTI17前未像模式6那样显式清PR，WFE后的清标志先于来源检查；模式迁移要建立本次事件证据。就绪等待含无限循环，按公共有界操作等待规则适配；真正睡眠中未退出仍由ATE超时处理。
4. 原SWD_CHECK_PASS/FAIL把PA13/PA14/PA11配置为推挽（public.c:158..175）。FAIL也会占用烧录口，与已讨论的失败保留SWD读4字节诊断原则冲突，不能原样搬到430。PerOFF也会提前把GPIO设模拟，需同时核对整个测试阶段，不能只改FAIL函数。
5. Standby RSS=0分支使用SET_BIT(...,0)，这不会清位；模式9也没有显式设置RSS。要核对冷启动初值并使目标配置明确，不依赖历史状态。模式5的PLL注释、POWER.h旧枚举及readme仅列旧功耗模式亦不能作为实际新模式协议依据。
6. 工程仍引用`../../Intergration_V01_06/CASE/EXTI.c`（uvprojx:566），审阅时该文件不存在。重构建前需解决源文件引用；本次没有修复或构建。目录既有HEX不据文件名推断对应当前源码。

## 后续讨论方向

沿用既有0x0D、三参数组织及6/7/8/9路径作为已存在参考，先核对430映射、有效睡眠/退出证据、ATE时序、失败读口与诊断边界，不另行新增RTC专用命令或重写唤醒框架。是否采用某种补强方式属于待确认/适配事项，本次查看源码不构成用户对新判定规则的确认。430正式工程尚未接入这些执行体。
