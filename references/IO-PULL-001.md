# IO-PULL-001：GPIO上拉/下拉电阻量测

2026-11-02本轮收尾：用户反馈“好了，IO都好了”。当前IO测试按用户报告登记整体通过，本轮相关现象关闭；此前“待复测/待查”描述保留为过程历史。细分原因和实测范围见[IO联调提醒](IO-SWD-LESSONS-20261102.md)，不将未披露的DC分组/PE7修复细节补写成Chroma或芯片缺陷，不把产品通过反馈自动改成整张通用方法卡confirmed。

2026-11-02用户现场报告RPD的PE7有问题。只读解码实际V01_00 PAT确认：RPD写GPIOE_MODER=00000880，PE7 MODE[15:14]=00；GPIOE_PUPDR=AAAAA22A，PE7 PUPD[15:14]=10；RPU对应PUPDR=55555115、PE7拉向01。因此PE7在PAT位流中已显式配置，不是PF7 Leakage旧版仅检查POR的遗漏。当前IOMUX R74标PE07-SWCLK、FT备用FBIST TCK，主SWCLK为PE5；旧资料仍写PA11/PA14且swd_mode编码冲突，不能据旧表修改启动选项或推定备用调试拉阻已隔离。异常是配置JUDGE还是测流/阻值FAIL、施压电压及实测电流仍待现场信息，不自动改PAT、屏蔽PE7或断言Chroma/芯片失效。

方法版本：0.1.0
状态：draft（SWD路径、PCD102范围已确认，ATE最终条件/限值另定）
更新日期：2026-10-29
用户确认依据：此前明确RPU/RPD只要SWD；本轮对“与Leakage同范围，保留PE3/PE5/PF0”回答“继续 同样的”。

## 分工与命名

RPU为实际上拉，GPIO输入、PUPDR=01；RPD为实际下拉，GPIO输入、PUPDR=10。SWD配置，ATE按真实电压差/电流量测判阻值。无集合固件/触发/诊断SRAM或CPU执行体，不写输出结果高低。

用户`D:/Codex/TEMP/pattern.xlsx`的Sheet1 R261..269名字为PT104_SWD_RPD_Test，却写0x55555555/上拉；R271..279名字为PT104_SWD_RPU_Test，却写0xAAAAAAAA/下拉。本产品新PAT按实际方向命名，不复制旧反名；ATE必须对应实际拉向选择施压/电流计算。

## PCD102范围与顺序

与Leakage同一86只拟测GPIO：A..D全16、E除3/5共14、F1..8共8；PE3/5保持SWD AF0，PF0现有NRST排除，F9..15无实际PAD。GPIO_COVERAGE.csv是配置/拟测清单，不是硅片实测覆盖记录。

1. 量产短连接，停核、默认HSI8、GPIO A..F门控。
2. 比较PF0 MODER低2位=11、PUPDR低2位=00，采用寄存器列表R17/R66声明的POR字段。
3. 直接写PUPDR，RPU A..D=55555555、E=55555115、F=00015554；RPD A..D=AAAAAAAA、E=AAAAA22A、F=0002AAA8。PE3/5上下拉均00。
4. MODER最后写，A..D=0、E=00000880、F=00000003。目标86脚为输入，PE3/5复用，F0保留声明POR模式。
5. 提交AP写、比较DP错误位；JUDGE通过后ATE释放待测数字驱动，转PMU施压/测流判定。

不像Leakage不写F口，本项为F1..8配置电阻会整字写F MODE/PUPD，只保留已知POR的PF0字段。不是任意状态动态读改写；F0前置不符即该版条件不成立，PAT没有按FAIL条件跳过后续写的分支，后续仍可能写固定字，不能当任意状态保留工具。不改NRST选项字节，不启动CPU。

独立默认上电、无应用/保持域振荡器等占用GPIO是前置条件。对任意前项状态或新封装需另核对，不能在不符状态下把配置或量测算PASS。

## ATE量测与未决点

方案P1851..1860：上拉Force0V，下拉Force相应电源高电平，原方案列30..50kΩ；CP3主表R42写45KΩ±15，规格列45KΩ±20，数值表达存在差异，不自动解释成百分比或替换ATE现有上下限。PAT不判模拟阻值，不写死电源/Force/采样时间。

使用该PAD真实上拉供电和实际Force电压差，不把所有PAD一律按同一电源或5V耐压条件处理。稳定等待和测流窗口由ATE设置，与PAT内事务耗时分开。

## 实现证据

当前包：`D:/Codex/KEIL/PCD102/05_SWD调试/SWD_IO_RPU_RPD_V01_00_20261029`及ZIP。PAT名PCD102_IO_RPU_KEEP_SWD、PCD102_IO_RPD_KEEP_SWD。

两份各2614向量，TS2=2us，名义5.228ms，不含上下电/测流/稳定和调用开销。实际位流、Parity/ACK/posted read、GPIO地址/顺序、86脚输入拉向、SWD复用、F0字段、两份仅六个PUPDR数据不同均离线检查通过。PF0错误字段六种组合在前置比较可判FAIL。

没有CPU程序或固件构建，未运行ATE编译器、未机台实测。README、源哈希、运行时间JSON和ZIP已同步；不能用静态配置校验代替模拟电阻量测。
