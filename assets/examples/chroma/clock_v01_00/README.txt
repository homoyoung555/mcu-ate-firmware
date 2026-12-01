PCD102 / PY32F430 时钟SWD量产写法 V01_00，2026-10-29

用户明确：照PT104示例写，量产测试以时间优先。本包统一替换之前14份调试写法。
PAT名称不变，文件在pat目录；需要以本包重新编译，不把同名旧PAT混入。
本包按量产写法组织，尚未机台验证，不因名称包含PROD就视为已经量产验收。
真实向量与CPU指令模型检查通过；新连接时序/删减后的整条PAT必须机台确认。

量产写法
保留已跑通的SWD激活向量、PE5/PE3和TS2=2us（500kHz），不靠提高SWCLK缩短时间。
激活后读DPIDR、请求调试电源并比较ACK位，设置AP，停核后直接配置本测试。
不再先完整跑HSI/MCO成品PAT，不再额外先输出HSI又关掉。
去掉固定4096周期的调试电源等待、1024周期停核等待、逐字SRAM/寄存器读回、
每次核心寄存器传输前后的反复状态读取；不为每个AP写单独读RDBUFF。
每个SWD事务仍比较ACK，写数据带正确Parity；保留必要功能状态比较。
末尾提交AP写并检查DP电源ACK和sticky错误，避免仅凭写请求ACK判整个配置有效。
不要把新的短连接整体通过状态继承自原完整基线；保留激活波形不代表整条新PAT已实测。

共同前置条件
每份独立上电、默认HSI8及POR电源配置；不是同次上电连续切换或任意运行固件的状态恢复脚本。
ATE保证应用尚未改变SYSCLK/PWR配置；NRST由既有上电流程释放，PAT仅两列，不驱动NRST。
NM已有程序时，需由现有测试入口保证上述状态，不能假定任意应用启动后仍保持默认配置。
PA8接ATE测频输入，CP原生SWD为PE5=SWCLK、PE3=SWDIO，TS和marker见ATE_SETUP.txt。
所有CPU辅助程序最终停核，MCO硬件持续输出；配置JUDGE通过后由ATE测频判定。

各项配置
HSI8：沿上电Trim，PA8/128，不读取或改写UID8。
HSI16/24/48：CPU执行用户PT104原短程序，逐颗从0x1FFF1A84/1A8C/1A90加载低16位Trim并设FS。
HSI Precheck/Check仍共用PAT、判限由ATE阶段分别设置；见LIMITS_HSI.txt。
HSE：CP外灌BYP1、FT晶体BYP0两份，均PA8/128；Target=实际输入Hz/128。
HSE固定等待沿原表656us，不宣称FT晶体全温压在656us内起振；测前等待由ATE按实际条件安排。
LSI：PA8不分频、标称32768Hz。CPU只置LSION，保留当前BDCR中已加载的Trim及RTC等字段。
LSI无额外固定起振等待；CPU执行及GPIO配置的实际耗时计入总时间，最后比较LSION/LSIRDY。
LSE：CP外灌/FT晶体两份，PA8不分频；PD13为OSC32_IN，PD10为OSC32_OUT。
LSE先清ON并比较ON/RDY为0，再沿PT104配置RDYSEL=11、DRV=11、BYP及ON。
不添加额外起振等待，RDYSEL11路径不把LSERDY当成晶体起振证据；ATE控制稳定等待和测量窗口。
LSI/LSE不套用LSI逐周期毛刺测试的±20%作为稳态精度要求。

PLL五组：均PA8/128，192MHz用Boost，其他组依赖POR默认Normal。
PCD102_PLL_HSI4_X10_PA8  HSI8/2 x10=40MHz，PA8=312500Hz。
PCD102_PLL_HSI8_X3_PA8   HSI8 x3=24MHz，PA8=187500Hz。
PCD102_PLL_HSI16_X12_PA8 HSI16 x12=192MHz，PA8=1500000Hz。
PCD102_PLL_HSE15_X2_PA8  HSE15 x2=30MHz，PA8=234375Hz。
PCD102_PLL_HSE12_X16_PA8 HSE12 x16=192MHz，PA8=1500000Hz。
HSE→PLL两组为CP外灌旁路，在PF1/OSC_IN提前提供相应12/15MHz。
沿PT104 HSE PLL块同时开启HSEBYP/HSEON/PLLON、共用656us；不叠加两段656us等待。
PLLRDY在GPIO配置前后各比较一次，替代旧调试版的四次工程采样；并非全窗口连续监测。
CPU始终使用HSI8/16，PLL192不作为SYSCLK，CPU/Flash不会被切到192MHz运行。
PLL ±0.5%的SPEC数学换算见LIMITS_PLL.txt，最终频率由ATE实测。

电源固定配置的适用范围
POR可写配置为HSION_CTRL bit25=1、MR_VSEL bit16=0，其他相关可写控制位为0。
Boost组直接写PWR_CR1=0x02010000；备份域访问组直接写0x02000100。
保留HSION_CTRL默认1，不原样照搬旧PT104的0x00010100。
Normal组不运行CPU改电源位，不配置不需要的PWR门控；本包不保留任意旧运行PWR状态。
未知LSI Trim绝不按默认常量覆盖：LSI/LSE仍需CPU对BDCR做32位读改写。

CPU短程序
使用0x20000000..0x20000023临时区（0x14未使用）及核心工作寄存器；不与需保留的诊断现场连用。
HSI原指令不改；LSI/LSE使用读-清位-置位-写回小程序，保留完整32位校准字段。
M33一次设置PRIMASK/MSP/xPSR后，沿原参考写PC、运行并等待1000us，然后停核。
不再逐字回读代码/常量，也不反复读PC/R0/R1；必要FS/ON/ready及外部实测负责功能判定。
程序无栈访问，不编程Flash/NM/OTP。LSE两次仅更新常量，重复运行同一段代码。

验证和文件
14份PAT真实位流独立解码：请求/数据Parity、ACK布局、AP posted read/RDBUFF、收尾sticky比较、
GPIO/IOMUX、HSI频档、HSE/LSE模式、PLL数学关系/时序和Boost固定值均检查通过。
63组实际注入指令Cortex-M33模型通过，覆盖不同UID/LSI Trim及备份域其他位，确认仅预期CPU写、无栈写。
模型不模拟调试电源实际响应、模拟时钟、真实访问权限和起振时间；未运行ATE编译器，未机台实测。
原版和量产写法的时间对比见PERFORMANCE_COMPARISON.txt；运行时间见下方，源证据见SOURCE_HASHES.json。
重建：python tools/build.py；检查：python tools/check.py（需unicorn）。

[PAT_RUNTIME_BEGIN]
PAT名义运行时间（TS2=2000ns，即每向量2us）

PAT名称 | RPT展开后的向量数 | 名义运行时间
PCD102_HSI8M_PA8_AUTO | 1873 | 3.746 ms
PCD102_HSI16M_PA8_AUTO | 4443 | 8.886 ms
PCD102_HSI24M_PA8_AUTO | 4443 | 8.886 ms
PCD102_HSI48M_PA8_AUTO | 4443 | 8.886 ms
PCD102_HSE_BYPASS_PA8 | 2299 | 4.598 ms
PCD102_HSE_XTAL_PA8 | 2299 | 4.598 ms
PCD102_LSI_PA8 | 4486 | 8.972 ms
PCD102_LSE_BYPASS_PA8 | 5978 | 11.956 ms
PCD102_LSE_XTAL_PA8 | 5978 | 11.956 ms
PCD102_PLL_HSI4_X10_PA8 | 2550 | 5.100 ms
PCD102_PLL_HSI8_X3_PA8 | 2550 | 5.100 ms
PCD102_PLL_HSI16_X12_PA8 | 5469 | 10.938 ms
PCD102_PLL_HSE15_X2_PA8 | 2550 | 5.100 ms
PCD102_PLL_HSE12_X16_PA8 | 2899 | 5.798 ms

计算：实际PAT展开后的向量数 × 2us；计入PAT内已有的全部等待和配置事务。
这是整条正常执行的名义时间，未测机台实际耗时；首个FAIL提前停止时不适用。
不包含上下电、继电器、下载/调用/采样切换开销、PAT外稳定等待及ATE测量窗口（测频/测流等）。
向量统计含START/STOP；边界周期以ATE编译器/执行器规则为准。
改变TS周期或PAT内容后须重新统计，不将此数值当额外等待时间。
[PAT_RUNTIME_END]
