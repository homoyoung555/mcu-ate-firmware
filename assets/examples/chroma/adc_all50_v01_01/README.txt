PCD102 三ADC全部50路单端 SWD/Excel接入版 V01_01_ALL50
日期：2026-11-03

本次使用
载入本包 program_PCD102_V0.4_ADC_SINGLE_ALL50_20261103.xlsx，再生成Chroma CP3程序。
IOMUX、ADC参数与6份ALL PAT已一起适配，实际发布后端生成的ADC段已验证。
ADC1/2/3分别判15/15/20路，总计50路=外部27+内部23；没有填充槽，没有单独的内部阶段。
每次capture每个真实通道各转换一次，结果仍由ATE判限。
尚未进行本版芯片/机台实测；外部仍是8MHz联调，不作为64MHz规格验收。

工作台输入
新Excel及6个新PAT将作为新文件放到工作台 input/workbook 与 input/chroma/pat_temp。
没有修改生成器代码，没有覆盖旧外部27路或内部独立阶段包。
通过Excel内已有Pattern Link，将六个PT104默认引用映射到以下ALL名称：
ADC1 config=PCD102_SWD_ADC1_ALL，capture=PCD102_ADC1_ALL_capture。
ADC2 config=PCD102_SWD_ADC2_ALL，capture=PCD102_ADC2_ALL_capture。
ADC3 config=PCD102_SWD_ADC3_ALL，capture=PCD102_ADC3_ALL_capture。
不要把ALL PAT改名覆盖旧PCD102_SWD_ADC1/2/3或旧capture；名称和内容配套使用。

IOMUX填写（按用户PCD009例表，PGA=OPA）
PB0  / OPA1_VINP0：ADC123_IN0。
PB5  / OPA2_VINP0：ADC123_IN1。
PC1  / OPA3_VINP0：ADC3_IN14/ADC123_IN2。
PC11 / OPA4_VINP0：ADC3_IN4/ADC123_IN3。
对应IOMUX B19、B24、B36、B46；单元格可在“/”后换行，生成器仍按“/”分割。
其中ADC123表示三个ADC同号内部通道，仍经OPA输出，不把这些通路称作硅片直接ADC PAD。
PC1、PC11原本的直接ADC3映射保留；原NC_PGA重复映射行A112:B115已清空，避免重复通道。
其余内部源恢复为INT_VREFINT、INT_BUFOUT、INT_VCC_DIV3、INT_DAC1_CH1/CH2、
INT_DAC2_CH1/CH2、INT_VREFBUF、INT_TS，保留真实ADC输入号，不压缩CH槽位。

用户本次批准的共用脚条件
ADC1/ADC2：PGA1..4均1.65V，由PB0/PB5/PC1/PC11分别施压。
ADC3：PGA1/PGA2仍1.65V；PGA3从PC1输入2.5V，PGA4从PC11输入0.1V。
因此ADC3的PC1直接CH14和PGA3内部CH2使用同一2.5V，只施压一次；
PC11直接CH4和PGA4内部CH3使用同一0.1V，只施压一次。
不再需要在外部/内部之间切换ATE电压，不新增上下电或复位。
ADC3 CH2 Target12412，范围12242..12582；CH3 Target496，范围326..666。
两路都保留原表±170LSB。ADC3原外部通道条件不变。
TS沿用户修正0.762V，Target3783，表中±172LSB，范围3611..3955。
其余卡控沿原表：一般±170，ADC2 VREFBUF±171；不擅自放宽。

实际调用与取数
当前生成器对每个ADC各进行一次POWER_ON、施压、config、capture、判限、释放及POWER_OFF。
每个ADC一份config、一份capture；内部/外部在同一份capture中，不需要额外POWER_ON。
IOMUX与ADC表使生成器自动施加本次电压；INT源不施加外部电压，由PAT配置前级信号源。
三份config均自带已验证的SWD连接/停核入口、每颗HSI16 Trim自动装载、源配置与ADC校准。
配好本ADC后可重复capture；若换ADC或运行会改变ADC/AP状态的其他PAT，重新执行对应config。

ADC1：真实CH0..14，240K/15字，读取K0..239。
ADC2：真实CH0..14，240K/15字，读取K0..239。
ADC3：真实CH0..19，320K/20字，读取K0..319。
每字连续16K，低16位原始DR，LSB先到；每个CH的起始K=实际CH*16。
所有槽都是该真实CH本次转换的结果，不再重复其他通道DR作填充。
CAP_MAP.csv逐通道列出源、输入PAD、时钟、采样周期及K位置。
不能混用旧外部包、旧内部独立包的配置/捕获PAT或旧NC_PENDING工作簿。

时钟/ADC配置
HCLK/PCLK为HSI16；从UID 0x1FFF1A84由CPU装载本颗16MHz Trim，不把Trim写成固定值。
外部通道使用ADC=PCLK/2=8MHz、2.5T，保持原调试条件。
内部通道使用ADC=PCLK=16MHz、247.5T。
按当前寄存器表ADC!R246，CKMODE01=PCLK/2，10=PCLK/4，11=PCLK；不能互换01和10。
CAP先采CH0..3内部，再切到外部，最后切回尾部内部通道。
每次切换先确认ADSTART=0，写ADDIS并确认ADC完全关闭，再改变共同CCR.CKMODE，
清标志、重新ADEN并检查ADRDY；同一共同块的另一个ADC保持关闭。
只是ADC内核分频切换，不改变ATE刺激或系统时钟。Cal只在config做一次，CAP不反复校准。
14bit、右对齐、独立单端、有限单次软件触发，无DMA/CONT/双ADC或差分。

内部信号源
四OPA为VINP0跟随器，MODE10/INTOEN1/EXTOEN0/EN1，CSR0x8101，不输出到外部PAD。
ADC1 CH12=VREFINT，CH13=Buffer选VREFINT，CH14=VCC/3。
ADC2 CH9/10=DAC1 CH1/CH2，12bit块40007400，数据1489/1365（约1.2V/1.1V）。
ADC2 CH11/12=DAC2 CH1/CH2，8bit块40007800，数据128/159（约1.65V/2.048V）。
DAC1 OC通过CPU读改写保留逐颗高位Trim；DAC2不套用DAC1的INTER使能位。
ADC2 CH13=VREFBUF2.048V，CH14=TS；ADC3 CH18=Buffer选VREFINT，CH19=VCC/3。
Buffer bit25=1选择VREFINT，bit24使能，有争议的bit26保持0正常模式。
VCC/3采用用户确认的ANACR bit5；ADC参考仍是VCCA3.3V，不改用VREFBUF。

SWD/内存边界
PE5=SWCLK、PE3=SWDIO；TS2=2us/500kHz。PE5必须RZ，TS与MARKERN配置必须实际生效。
保留每笔ACK、写Parity、AP posted-read后DP RDBUFF，以及转换EOS/EOC与OVR检查。
固定16K接口下返回读Parity为X，没有采集或比较；DR高16位比较0，低16位完整交给ATE。
CPU零栈短程序只使用SRAM 20000100..20000123、20000140..20000163；不写Flash/OTP。
这两段是短程序和常量，不是ADC结果区；所有ADC结果直接读DR。
入口要求已上电、HSI系统时钟和原生SWD可用；用于POR或配套ADC流程，不保证任意PLL系统恢复。

名义PAT时间（TS2=2us、已展开RPT；不含ATE供电/继电器/PPMU/取数/函数开销）
PCD102_SWD_ADC1_ALL       15.596ms
PCD102_ADC1_ALL_capture   26.212ms
PCD102_SWD_ADC2_ALL       23.696ms
PCD102_ADC2_ALL_capture   26.212ms
PCD102_SWD_ADC3_ALL       15.596ms
PCD102_ADC3_ALL_capture   33.742ms
六PAT合计               141.054ms
config中的500us校准等待及CPU短程序1000us等待沿既有基线；capture不重复这些等待。

验证结果与范围
EXCEL_VALIDATION.json：IOMUX映射、无重复PGA声明、两路目标/TS修正、数值类型、改动范围和视觉检查通过。
GENERATOR_VALIDATION.json：实际发布EXE后端生成；50路判限/全部上下限、共用脚去重刺激、
240/240/320K布局、六实际PAT引用及源文件逐字节一致，ADC资源STUB=0。
DIGITAL_VALIDATION.json：实际六PAT解码、81批数字回放、源/采样错误注入、缺少config拒绝通过；
执行实际M33 helper字节，覆盖不同UID及DAC Trim，验证合法关闭ADC再改CCR、全部50路真实槽位。
CRAFT_VALIDATION.json：使用本版实际生成的CP3 pin.dec，真实DEC和6PAT编译通过。
尚未进行整套PLN完整编译或芯片/ATE实测，不以数字模型替代模拟精度证据。
完整CP3草稿还有本轮ADC之外的60个占位资源，不能把这次ADC接入当作整套CP3已发布。
本版每路每次仅采1点，没有10次去极值平均；统计仍由ATE负责。
外部64MHz规格条件、双ADC1/3、差分不在本版新增完成范围内。

来源
用户2026-11-02测试条件图、2026-11-03内部源/TS/共用脚确认；PCD102当前寄存器/IOMUX/头文件。
PCD009 V1.0的IOMUX填写约定；旧外部27路与内部23路PAT的已核对SWD/零栈helper基线。
本目录是当前50路单端接入版本，旧包仅留作追溯；不修改另一会话负责的集合固件。
