# ATE工程示例索引

整理日期：2026-11-30。用于编写Chroma/S100代码时快速定位可借鉴的实现；不是新的测试标准、默认参数表或“全部已上机通过”清单。关键源码、SD/PAT、接入说明和原验证记录已随skill打包在assets/examples；项目原件保持原样。

先读本次实际工程；以下链接使用仓库内相对路径，关键源文件身份见[来源快照](ate-code-example-sources.json)。完整收录清单见assets/examples/manifest.json。历史正文中的本机路径保留作来源，实际读本索引链接和清单path。文件更新后重新核对版本及现场修正，不凭路径同名继承旧证据。找不到示例时说明缺失并继续使用已有真实资料，不虚构API。

## 按任务选择

| 想编写的内容 | 优先示例 | 可借鉴部分 |
| --- | --- | --- |
| S100 COMP功能/offset/延迟/窗口 | S100-COMP | PLAN组织、switch选路、动态标签、两点卡限、PPMU/数字交接及PRJ/TIM增补 |
| S100 ADC采集与拆数 | S100-ADC | 连续DAQ窗口、TRIG过滤、逐Site还原和通道顺序 |
| PLL及其他测频 | CLOCK | Chroma配置PAT→JUDGE_FREQ；S100 RUN_PATTERN→TMU的两套写法 |
| RCC连续切档 | RCC | INIT与多模式连续调用、分频后通信、目标频率与测量状态 |
| Chroma ADC完整测试函数 | CHROMA-ADC | 施压、config/capture、读K缓冲、逐CH判限及Excel生成接口 |
| Chroma COMP固定组合配置 | CHROMA-COMP | 输入/输出映射及PAT选择；不把配置资源当完整模拟测量函数 |
| Chroma PVD扫翻转 | CHROMA-PVD-CP1 | 每Site两方向翻转记录、有效性标记及针卡特定调压 |
| Chroma PVD四点窗口 | CHROMA-PVD-CP3 | 四点施压/HH-LL观察，与扫翻转方法区分 |

## S100-COMP：PT104/PCD009 FT

基线：[三封装共用V00_07](../assets/examples/s100/comp_v00_07)。

- 主代码：`01_COMP_Test_三封装共用.txt`，带`02_顶部变量.txt`、`03_START_UP追加.txt`、`04_PRJ追加.txt`、`05_TS_COMP100_时序追加.txt`及34份SD。
- 可复用结构：按case配置/施压、公共段调用FUNC子标签；封装mask筛选；静态两点offset、双向延迟和两组窗口分开实现；COMP4先测各Site的实际参考电压再作相对刺激。
- 产品依赖：三封装共有引脚、OPA4/COMP4连接、窗口路由和示例电压。两点结果不等于测出了offset数值；100ns时限需实际TIM和板级条件配合。
- 验证状态：位流/映射/主机模型核对；未S100原生编译，未整项机台验证。完整PRG/PRJ为评审副本，未包含全部旧资源及TIM/HED。
- 后续[SWD 10MHz V00_08](../assets/examples/s100/comp_swd_v00_08)仅含SD及等待适配，不提供整PRG。用户单个D03资源通过，整批不继承该结论；现场PRG修正须保留。

## S100-ADC：PT104/PCD009 FT双ADC与差分增补

基线：[补充V01_01](../assets/examples/s100/adc_dual_diff_v01_01)。主代码`03_新增PLAN.txt`，配套全局/START_UP/PRJ片段、5份SD及记录工作簿。

可借鉴连续设置DAQ范围→TRIG过滤→逐Site读全16bit→还原物理通道→GBX判限。双ADC448bit/28字、ADC2反序，差分32bit/2字；范围和反序必须与本批SD配对。

用户报告双ADC问题由ATE采集区间写法解决，修正为一次连续`CAP_00..CAP_13_END`；记录在`机台反馈_20261104.json`。差分类似修改没有获得新通过反馈。本增补未原生编译；README保留了交付时历史状态，后续用户反馈只覆盖实际双ADC项。

不沿用到PCD102的14bit、50路布局；也不把本例`AC_IGNORE_FAIL`窗口内的协议检查描述成完整保留。

## CLOCK：同一测频思路，两套平台实现

Chroma历史代码：[PT104 CP3 PLN](../assets/examples/chroma/pll_legacy/Pll_Test_原函数.txt)，实际函数`Pll_Test()`。可借鉴`JUDGE_PAT`后`SET_TFTM_MODE/JUDGE_FREQ`测量及日志组织；PA8、PLL组合、限值和50ms均是旧产品参数。本索引未验证该历史完整工程，不标为新项目通过基线。

S100历史代码：[V00_07评审PRG](../assets/examples/s100/comp_v00_07/Z_PY32F420A_C8_25C_V00_50_1SS_FT.prg)，`@@PLAN PLL_check`。可借鉴`RUN_PATTERN`后TMU start/stop、平均、超时及测频判限。该PLL段是继承的历史代码，并非COMP V00_07新开发或验证的范围。

PCD102配置资源：[SWD_CLOCK_PROD_V01_00](../assets/examples/chroma/clock_v01_00)，`ATE_SETUP.txt`、`LIMITS_PLL.txt`及14份PAT。五组PLL、外灌条件、PA8分频和短流程前提按本包及[产品时钟记录](PCD102-SWD-CLOCK-PROD-V01_00.md)；2026-11-02用户报告实际频率测试整体通过，未提供完整逐PAT/温压/site矩阵。PAT配置通过不代替ATE频率测量。

## RCC：PCD102连续切换V01_04

基线：[SWD_RCC_CONT_V01_04_TS2_RPT](../assets/examples/chroma/rcc_cont_v01_04)，先读`README.txt`与`ATE_RESULT_20261124.json`。

这是7份PAT及连续调用说明，不是新写的整套PLN函数。可借鉴上电INIT一次→六档连续/重复调用→每档实测PA8；下一档自身恢复通信分频，不在测量前恢复被测分频。仅用原TS2，在RZ脉冲间插低保持延长有效间隔；RPT高不能当作单纯延时。

用户2026-11-24明确确认当前V01_04 PASS；DEC/7份PAT原生编译和连续切换数字回放通过，未编译完整现场PLN。该产品五档目标187.5kHz，HCLK/512为93.75kHz；相同输出不一定是没切档。历史S100/Chroma旧`RCC_Test`的CPU/外灌流程与本项不同，不凭同名替代。

## CHROMA-ADC：PCD102 ALL50 V01_01

基线：[SWD_ADC_SINGLE_GEN_V01_01_ALL50](../assets/examples/chroma/adc_all50_v01_01)。主代码`ADC_GENERATED_FUNCTION.txt`，配套工作簿、6份PAT、`CAP_MAP.csv`及验证记录。

可借鉴每ADC的POWER_ON→PPMU施压→config→逐Site capture→READ_CAPTURE_MEM_BLOCK→按16K槽/LSB还原→逐CH判限→释放/关电。该产品ADC1/2各15路、ADC3为20路，14bit，外部8MHz/内部16MHz联调，不能当成外部64MHz正式验收条件。

证据：实际生成函数与表格/PAT映射核对，数字验证及DEC/6份PAT原生编译通过；完整PLN未编译，本包机台状态未确认。后续实际版本、内部源条件和时钟应从当前项目记录核对，不用本历史包覆盖现场较新版。

## CHROMA-COMP：PCD102固定外部组合

基线：[SWD_COMP_EXT_V01_00](../assets/examples/chroma/comp_ext_v01_00)，`ATE_SETUP.txt`、`PIN_PATTERN_MAP.txt`、`CASE_IDS.json`及79份PAT。

可借鉴按实际实例/INP/INM/OUT选择固定资源和检查引脚/AF映射；这些是配置与选择参考，不提供完整模拟施压/offset/速度的ATE测试函数。位流及数字配置模型通过，未ATE编译/机台验证。不要把S100的20组、三封装公共脚或PT104内部连接移植为430事实。

## CHROMA-PVD-CP1：V01_10配套扫翻转

基线：[CP1 V01_10的Chroma扫压目录](../assets/examples/firmware/cp1_pvd_v01_10/Chroma扫压)。主代码`Pvd_Shmoo_CP1_直接加入PLN.txt`，接入见`README_怎么加入CP1和看数据.txt`。

可借鉴下降/上升起点验证、逐Site首次翻转锁存、FOUND标记、数据与日志分离、只隔离搜索比较的累计结果影响。配套固件帧`01 0E level`，输出跟随PVDO，HH不是最终测试完成PASS。

72Site偶/奇分组、PD10发送及PD10/PC1观察、VCC6与VREFP连接、1..7档、10mV及等待均是本例参数；重用时核对实际针卡和SPEC。软件验证覆盖72Site×7档及11类场景；固件构建通过，Chroma原生编译和机台实测未完成，不列为量产标准。

## CHROMA-PVD-CP3：四点窗口候选

基线：[ATE_PVD_V01_00](../assets/examples/chroma/pvd_four_point_v01_00)，`Pvd_Test_直接替换.txt`与`README_怎么替换和运行.txt`；更多依据见[产品记录](PCD102-CP3-PVD-ATE-V01_00.md)。

四点LL/HH/HH/LL用于窗口资格检查，不搜索精确翻转电压；供电函数沿该CP3资源，不能换进CP1。直接修正生成函数未改生成器，再生成会覆盖等待等修正。数字/ARM配对检查通过，未Chroma原生编译/机台实测。

## 新近S100合并PRG补充

[ADC/HSE/LSE/VREFBUF V01_09候选](../assets/examples/s100/adc_current_prg_v01_09)保留实际PRG和原编译记录；可借鉴多项功能合并时保留既有BOOKING/START_UP、PPMU放电与继电器交接。0错误/0严重警告/36沿用警告是原编译证据，机台仍待复测。它是PRG替换示例，不能与较早V01_01的全部SD混用；详细演进见[既有ADC记录](PCD009-ADC-AVG10-20261125.md)。
