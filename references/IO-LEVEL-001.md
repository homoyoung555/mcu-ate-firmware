# IO-LEVEL-001：推挽高/低电平负载量测

2026-11-02本轮收尾：用户反馈“好了，IO都好了”。当前IO测试按用户报告登记整体通过，本轮相关现象关闭；此前“待复测/待查”描述保留为过程历史。细分原因和实测范围见[IO联调提醒](IO-SWD-LESSONS-20261102.md)，不将未披露的DC分组/PE7修复细节补写成Chroma或芯片缺陷，不把产品通过反馈自动改成整张通用方法卡confirmed。

2026-11-02后续用户确认“连续跑的问题你破案了”，登记VOL→VOH不能连跑已定位于ATE PDCL交接；不再将该项列为未确认或归因GPIO不能连续切换。DC1..5可测/DC6..11失败另案未结，用户仅表示可能是Chroma程序，不能登记为已确认机台根因或全部IO实测通过。用户另报告RPD的PE7异常，见IO-PULL-001，不能与PF7 Leakage混为一项。

2026-11-02用户现场补充：VOH的DC1..5合格、DC6..11不合格，且VOL后接VOH报FAIL，要求保留SWD后应可连续运行。按实际交付两PAT解码、用户11组86只逐脚核对，未发现DC6..11漏写MODER/ODR/OTYPER/OSPEEDR/PUPDR；VOL→VOH、VOH→VOL及同方向重复的数字寄存器模型均可成立。不得再以README独立POR前提直接断言本两PAT必须掉电才能切换，也不能仅因测压FAIL宣称漏配。

已提供的旧CP3 PLN快照`_codex_build/ae_temp_review_20261029/extracted/PCD102/CP3/.../V_PCD2604V1_PY32F430A_25C_V00_50_5SC_CP3.pln`的Dc_Volvoh_Test在VOL JUDGE后第2613行断开IO_ALLPINS的PDCL，VOH JUDGE第2632行之前未接回SWD两脚。这是该快照中的连接问题，若现场沿用则第二PAT无物理SWD通路；不能把旧快照等同当前现场已确认根因。下一SWD PAT前须释放其PPMU、恢复PE3/PE5的PDCL，测量普通IO时仍释放普通数字驱动，不必重上电。DC6..11的测压FAIL尚未确定原因，需当前流程/真实测值；不自动修改PAT或现场PLN。完整逐脚及连续模型结果、交接示例在`PCD102/99_过程记录/VOH_VOL现场核对_20261102`。

方法版本：0.1.0
状态：draft
更新日期：2026-10-29
确认与选择依据：用户已明确VOL/VOH仅SWD、量产时间优先、照给的PT104示例。对“只做最高档或覆盖四档”的问题回复“继续”，本轮按既有明确指示选择示例最高速OSPEEDR11；不把该回复登记为全部四档矩阵已确认。

## 角色与本批范围

SWD直接配置推挽/无上下拉、输出速度和高低电平，ATE施加4mA/8mA负载并测压判限。VOH是DUT供流、ATE吸流；VOL是ATE供流、DUT灌流，API电流符号按机台实际定义。高/低输出不是CPU PASS/FAIL，不运行固件、不用公共诊断SRAM。

PCD102沿前两项86只拟测IO：A..D各16、E除PE3/5共14、F1..8共8，PE3/5保持AF0 SWD、PF0现有NRST排除。该范围由前项确认沿用；不把专用电源/参考/NRST当普通GPIO量测。

## 原参考与执行

用户`D:/Codex/TEMP/pattern.xlsx` Sheet1 R217..237 VOH、R239..259 VOL：OTYPER推挽、OSPEEDR最高、PUPDR无拉、ODR目标值在先、MODER输出在后。本批只适配芯片地址、A..F和保护脚，量产短连接/直接写，不复制完整MCO前缀或逐字回读。

1. 独立默认上电/HSI8/无应用与活动外设占用，短连接停核，启A..F门控。
2. 比较PF0 MODE0=11、PUPD0=00，沿声明POR保留F0的MODE3、PULL0、TYPE0、SPEED0、ODR0，不改NRST选项。
3. 设置OTYPER0、OSPEEDR11、PUPDR0。E口类型/速度/拉向沿原例整口设置，SWD AF模式及AFR保留；不是保持通信脚每个控制位不写。
4. 预装全部目标ODR（VOH为1，VOL为0），然后才写第一笔输出MODER，避免启用时反向电平。
5. A..D MODER55555555、E55555995、F00015557。F9..15无PAD，F0按上述POR字段保持。
6. 提交AP写、比较DP错误位；配置完整JUDGE通过后ATE分组加载及测压。

与Leakage不同，本项会写F口整字，仅保留已知POR的PF0字段；不是任意状态RMW。MODE/PUPD前置不符则该版条件不成立，固定PAT没有按失败条件跳过后续写的分支，不能在不符状态下当动态保留工具。

## 驱动称谓与ATE条件

实际GPIO寄存器是OSPEEDR[1:0]=11，当前表称非常高输出速度。SPEC电气表另称IODRV，尚未明确给出该别名和OSPEEDR一一映射；本包不声称另设了已确认的IODRV寄存器或覆盖了四档驱动矩阵。此点作为产品映射边界保留，不能因名称相似跨产品套用。

CP3主表R43要求4mA/8mA拉灌；测试方案P1865/P1895要求每颗DUT ΣIio≤100mA。86只配置输出不等于86只同时满负载：ATE分组施流，单考虑被测负载时4mA≤25只、8mA≤12只，有其他IO电流须扣除/留余量。PAT不逐脚轮询等待，不增加20mA专项或额外温压矩阵。

原方案00/01/10和11/8mA、11/20mA有不同电气条件；本轮不冻结全部矩阵和限值。参考例中的4/8mA VOH/VOL限值按真实供电/对应PAD在ATE执行，不由GPIO写值代替模拟量测。

## 当前实现与证据

包：`D:/Codex/KEIL/PCD102/05_SWD调试/SWD_IO_VOL_VOH_V01_00_20261029`及ZIP，PAT名PCD102_IO_VOH_KEEP_SWD、PCD102_IO_VOL_KEEP_SWD。

两份各4378向量，TS2=2us，名义8.756ms，不含PAT外稳定、加载/测压、上下电和调用开销。位流/Parity/ACK/posted read/错误位、86脚推挽/无拉/速度11/高低、保护字段、全部ODR先于MODER，以及两份仅六个ODR数据差异检查通过。

无CPU程序、无Keil构建，未ATE编译、未机台实测。README/运行时间/源哈希/ZIP同步；静态检查不能证明真实驱动电压、模拟能力或机台通过。
