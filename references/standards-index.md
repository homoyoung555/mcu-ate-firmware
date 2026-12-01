# 测试标准目录

## ATE编写能力入口（2026-11-30）

用户明确把Chroma和S100 ATE代码编写纳入本skill。按[编写指南](ate-code-authoring.md)选择平台，再读[Chroma](ate-chroma.md)或[S100](ate-s100.md)，从[工程示例索引](ate-code-examples.md)定位已有COMP、PLL、RCC、ADC和PVD代码。这四份是实现指南与参考索引，不属于下表的测试方法确认卡；示例的产品参数与验证结论分别保留。CP1 PVD V01_10及Chroma扫压已生成、软件检查通过，原生ATE编译与机台实测仍未完成。

## 产品记录与测试方法

PCD102 CP1当前冻结入口：[V01_06](PCD102-CP1-FINAL-V01_06.md)（2026-11-18，用户确认wakeup、功耗、IWDG RUN通过）。LPTIM Stop1/LSI唤醒已获下一版开发授权；旧“CP1 IWDG未解决”仅指V01_03等历史，不扩大到15/03或完整温压/site矩阵。

IIC脚滤波SWD当前入口：[IO-FILTER-SWD-001](IO-FILTER-SWD-001.md)（draft v1.1.0；PCD009 NRZ主流程2026-11-11用户报告通过）。按两套时序、有效SWCLK及ACK位置复用冻结包；普通L/短H。逐脚GPIO ENS与I2C专用FLTEN的映射及其他未确认覆盖分别登记，旧RTO/多批扫描只保留历史追溯。

PCD102频率状态更新（2026-11-02）：用户报告当前实际执行的频率测试全部通过，见[时钟当前基线](PCD102-SWD-CLOCK-PROD-V01_00.md)。后文未实测描述为反馈前历史；不扩展到未列明CP/FT分支、温压或Trim/启动短窗口。

IO测试编写/失败分析先读[IO联调提醒](IO-SWD-LESSONS-20261102.md)：PCD102本轮已获用户整体通过反馈，复用方法及真实证据边界见该卡。

PCD102时钟SWD当前优先入口：[量产写法V01_00](PCD102-SWD-CLOCK-PROD-V01_00.md)。用户要求照PT104量产示例、时间优先；14份同名PAT已统一，旧五包归档。主机位流/63组指令模型通过，未机台实测；不要回到旧54..75ms PLL调试流程。

PCD102 CP3/FT最新产品实现见[DAC参考手册 V01_14](PCD102-CP3-FT-DAC-RM-V01_14.md)：用户决定按RM，17五参数/EXTCH00共享输出/同配置只改码，38个SPEC码点；实际PAD及参考行为待ATE核对，不判HH。继承[COMP外部 V01_13](PCD102-CP3-FT-COMP-EXT-V01_13.md)、[PLL READY V01_12](PCD102-CP3-FT-PLL-READY-V01_12.md)及V11 IWDG/ADC64。14套软件回归通过，未ATE验证；COMP内部/窗口、ADC1/3仍保留，DAC自动Trim仍pending。[第一批V01_00](PCD102-CP3-FT-PHASE1-V01_00.md)保留来源，不把旧版实测当本HEX实测。

PCD102独立SRAM优先读[2026-10-29 V01_08通过基线](SRAM-REFERENCE-PCD102-V01_08.md)和[迁移检查](SRAM-PORTING-001.md)：分段48KB，Standby仅SRAM3、约60ms RTC/醒后8MHz/PD10-PC1；推荐Standby HEX获用户通过反馈，同包Stop1未单独实测。后文2026-10-26记录为其他CP1功能及旧交付的历史入口。

当前PCD102 CP1实现证据优先读[2026-10-26交付记录](PCD102-CP1-20261026.md)：四集合目标及三独立SRAM目标，Flash160/192、RWW144、SRAM192/48KB；LSI/POWER/Flash/RWW已接入。CP1 PD7不是CPU NRST，用户改用RTC约1秒；Stop1另含PC1版本。下表历史“未接入”范围由该产品记录更新，方法状态不因构建/仿真自动改为confirmed或硬件通过。


用户要求逐项讨论、确认并记录为跨产品标准。FLASH-HF-001和IWDG-RESET-001操作方法已于2026-10-19确认，RTC-FUNC-001、FLASH-RWW-001和VBKP-RESET-001已于2026-10-21确认，STANDBY-WAKE-001、通用唤醒架构WAKE-SELECT-001及接收组织WAKE-PROTOCOL-001已于2026-10-22确认；其他项目的确认范围分别见标准卡，产品参数/接口适配和构建/硬件证据另行登记。420整合版的用户实测反馈是一个产品的证据，不代表下列全部测试已标准化或全部实测。

标准ID用于追踪方法，与CP表格行号、序号和固件命令编号无关。以下是待讨论目录，具体边界在讨论时拆分；未有标准卡的项目不是已定义标准。

| 方法候选ID | 讨论主题 | 状态 |
| --- | --- | --- |
| ATE-WORKBENCH-001 | [新项目的用户/Agent协作工作台](ATE-WORKBENCH-001.md) | confirmed v1.0.0（2026-11-23）；新项目确认后进入实现时同步建立，双向操作与持久化、开发/实测分开、文件地址与版本历史可追溯；已单独授权PCD102本机双向Demo，入口见卡；不是多电脑正式部署 |
| ATE-WORKBOOK-PAT-001 | [PAT与配套Excel共同交付](ATE-WORKBOOK-PAT-001.md) | confirmed v1.0.0（2026-11-03）；用户要求后续Agent同时编写PAT和填写Excel，核对实际生成接口、资源名称、数据布局、判限及编译证据；产品参数和硬件实测另记 |
| SWD-PRODUCTION-001 | [时间优先的量产PAT编写](SWD-PRODUCTION-001.md) | confirmed v1.0.0；沿用户PT104示例直接写、必要短程序/状态、禁止调试开销默认带入；产品机台实测另记 |
| DEBUG-SRAM-001 | [ATE读取固定SRAM诊断现场](DEBUG-SRAM-001.md) | confirmed v1.1.0；430公共诊断及CP/FT结果路径四配置回归/构建/镜像检查通过（2026-10-26）；用户明确FBIST与固件分开测试，撤销CP重入FBIST读码议题，既定固件诊断规则不变；外设/复位续测及硬件实测未完成，SRAM/PVD例外不变 |
| DIAG-CODES-001 | [公共4字节诊断码表](DIAG-CODES-001.md) | confirmed v1.0.0（2026-10-23）；已列TT/SS/PP/EE固定表获确认，TT首版尽量对齐同功能命令并跨产品稳定，后续Agent结合实际固件版本/ATE日志分析；不改4字节或新增发送命令，未列细分另登记 |
| RESULT-QUALIFY-001 | [最终完成与烧录口空闲状态的区分](RESULT-QUALIFY-001.md) | confirmed v1.0.0；430 CP_PD89/FT_PE5/FT_PE7已接最终HH及PP32/EE00保护，四配置回归/构建/镜像检查通过（2026-10-26）；FBIST与Keil固件分开测试，不强加FBIST下载/掉电步骤或读码重入，ATE负载/基线/裕量待实测，专用例外保持 |
| ATE-INTERFACE-001 | [发送编号与配置登记](ATE-INTERFACE-001.md) | confirmed v1.0.1（2026-10-23）；18..1B、PWR80及模式/来源、BKP03、LSI A5和旧帧兼容已定，关联已确认生命周期；其余分支宽度/产品交接及实现另落实 |
| ATE-LIFECYCLE-001 | [测试完成、保持与再次调用](ATE-LIFECYCLE-001.md) | confirmed v1.0.0（2026-10-23）；一次性结果保持后ATE复位开始下一项且不必重下载，连续配置按原方法免复位，FAIL先读现场后恢复，预期复位先续测；无全局END/自动清错，产品交接时序另落实 |
| FT-CONFIG-001 | [测试阶段FT配置及出厂清理](FT-CONFIG-001.md) | confirmed v1.0.0（2026-10-23）；FT起始1900..192F固定48字节、固件只读、生产出厂清理；源码迁移/主机检查/配置单元目标编译通过，现已纳入430诊断联调版整工程链接，无硬件实测 |
| HSI-TRIM-001 | [CPU辅助HSI校准](HSI-TRIM-001.md) | draft；独立固件采用用户指定PCD101 V01_12定版流程/算法及无残差拦截语义，Check±0.4%独立；430硬件/写入及公共接口待适配 |
| HSI-PRECHECK-001 | [校准前频率检查](HSI-PRECHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft；SWD/封装后Trim前/全档/沿用封装前Trim/PCD102限值±1.5%已确认；具体配置待落实 |
| HSI-CHECK-001 | [独立频率检查](HSI-CHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft；集合pattern发送选择/双路径/固件选脚/逐档免复位切换、PCD102分频128/验收±0.4%已确认；数据加载/同步/映射待讨论 |
| HSE-CHECK-001 | [HSE外灌/晶振测频](HSE-CHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft v0.1.1（2026-10-29）；CP BYP1/FT BYP0、PA8及128分频已确认；两PAT已生成/位流核对，FT建立时间/判限及机台实测待落实 |
| HSI-STARTUP-001 | [HSI唤醒启动短窗口检查](HSI-STARTUP-001.md) | 测试口径已确认（2026-10-19）：HSI8M/100kHz参考/Stop1事件唤醒/首三个连续完整周期，±15/20/25%由参数选择；完整卡draft，430采集与公共交接待落实 |
| LSI-PERIOD-001 | [连续周期/停振检查](LSI-PERIOD-001.md) | draft v0.3.1；0C入口及监测内结束A5已确认，接收期间持续采集、有限尾部后最终PASS、监测/FAIL保留SWD；受控弱下拉静态HH方向已定，430采集/时序及实现待落实 |
| LSI-CHECK-001 | [LSI稳态频率检查规则](LSI-CHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft v0.1.3（2026-10-29）；PA8不分频、32768Hz已确认；SWD V01_01及保留Trim的CPU指令模型完成，CP3限值/机台验证待落实 |
| LSE-CHECK-001 | [LSE稳态频率检查规则](LSE-CHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft v0.1.1（2026-10-29）；CP外灌/FT晶振两份、PA8不分频；撤销错误5秒等待，恢复示例RDYSEL11，V01_01位流及30组模型通过；ATE稳定/实测待落实 |
| PLL-CHECK-001 | [PLL五组稳态测频与锁定读回](PLL-CHECK-001.md) | 2026-11-02当前频率整体通过获用户反馈，具体执行矩阵未单列；此前记录：draft v0.1.0（2026-10-29）；五组/PA8分频128/192MHz Boost已确认；五份CP SWD PAT位流及45组M33模型通过，四次离散ready比较，未ATE编译/机台实测 |
| CLOCK-CHECK-001 | [统一Clock Check固件入口](CLOCK-CHECK-001.md) | draft v0.1.7；2026-11-23 PCD102 V01_12 READY检查并入PLL输出，软件通过待ATE；2026-11-02旧频率整体通过反馈不扩展到本HEX。入口18、固件合并时钟/SWD分别组织、LSI/LSE不分频、PLL五组及Trim独立沿原决定 |
| SRAM-RUN-001 | [运行模式CPU SRAM图形读写](SRAM-RUN-001.md) | draft v0.1.4；独立/早期零栈/无诊断字已定；430 V01_08 Run分段48KB及最终指令模型通过，推荐Standby串联目标获用户通过反馈；其他产品参数另适配 |
| SRAM-RET-001 | [低功耗SRAM数据保持](SRAM-RET-001.md) | draft v0.1.4；430 V01_08 Standby仅SRAM3 16KB、约60ms RTC、醒后8MHz获用户通过反馈；Stop1分段48KB仅软件验证；PT104 NRST持时作为独立参考分支保留 |
| WAKE-SELECT-001 | [通用低功耗唤醒选择接口](WAKE-SELECT-001.md) | confirmed v1.1.2（2026-10-23）；通用架构及已定简化方法保持，WKUP方法已确认/无针不算覆盖；PVD唤醒暂缓且06保留，不影响原PVD测试及其他来源 |
| WAKE-PROTOCOL-001 | [通用唤醒PWR参数接收与结果交接](WAKE-PROTOCOL-001.md) | confirmed v1.0.1（2026-10-23）；原0D三参数保留、第三参数80后按模式/来源接参，收齐校验自动执行、有效退出恢复后完成，复位类不重发；分支字段/时限及结果电气条件待落实 |
| WAKE-PARAMETERS-001 | [通用唤醒参数表达与字段表](WAKE-PARAMETERS-001.md) | confirmed v1.2.6（2026-10-23）；GPIO/RTC/IWDG/LPTIM/普通COMP/WKUP及NRST简化方法已定；PVD唤醒暂缓，I2C/LPUART依用户跳过逐项讨论，具体宽度/产品证据另落实 |
| WAKE-TIMER-001 | [RTC/IWDG/LPTIM唤醒参数与判定](WAKE-TIMER-001.md) | draft v0.5.0；RTC/IWDG及LPTIM内部/外部方法均已另卡确认；具体编码/宽度、430冲突/时限和其他特殊类型继续落实，不扩大实测结论 |
| LPTIM-INT-WAKE-001 | [LPTIM内部定时唤醒](LPTIM-INT-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；固定软件启动/单次/中断，源/分频/计满比较及必要计数值可选，目标事件核对恢复后完成，不把写完成当计满，不加精确时间判限；宽度/430证据另落实 |
| LPTIM-EXT-WAKE-001 | [LPTIM外部计数与硬件触发唤醒](LPTIM-EXT-WAKE-001.md) | confirmed v1.0.0（2026-10-22）；三路径独立选择/判定、关闭替代或提前唤醒、按有效沿计数及初始化时钟条件已定；编码与芯片证据另落实 |
| PWR-WAKE-001 | [低功耗电流与退出/唤醒](PWR-WAKE-001.md) | draft v0.5.1；纯功耗、Standby两路、全源架构及PWR显式扩展接收组织已定；源细节/数字编码及实现待落实，针卡不裁剪固件能力 |
| STOP-WAKE-001 | [Stop0/Stop1选路与退出判定](STOP-WAKE-001.md) | draft v0.3.5；GPIO/RTC/IWDG/LPTIM/普通COMP及NRST方法已确认，PVD唤醒暂缓，I2C/LPUART不再逐项讨论；芯片条件/冲突和实现仍需落实 |
| STANDBY-WAKE-001 | [Standby RTC/IWDG退出及启动续测](STANDBY-WAKE-001.md) | confirmed v1.0.1（2026-10-22）；RTC/IWDG两路执行与判定已定；当前针卡调用范围不裁掉通用固件WKUP/NRST能力，具体430条件/时长/字段/接口待适配 |
| WKUP-WAKE-001 | [Standby专用WKUP引脚唤醒](WKUP-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；仅选合法实例、固定上升沿/ATE先低后高，Standby早期阶段及唤醒证据核对恢复后完成，不重下载重发；当前无针不算覆盖，映射/宽度与430证据另落实 |
| NRST-WAKE-001 | [NRST低功耗复位退出](NRST-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；进入前记录阶段、ATE施加NRST、启动早期核对本次阶段/真实外部来源（Standby还需可用待机证据）后恢复报告，零附加参数/不重下载重发，独立SRAM流程保持；产品状态/时序另落实 |
| PWR-DELTA-001 | [HVS前后Standby电流差](PWR-DELTA-001.md) | 本轮排除（用户要求，2026-10-21）；所属新增10组全部不需要，不继续讨论或开发，不影响已确认普通Standby功耗测试 |
| RTC-WAKE-001 | [Stop0/Stop1的RTC定时唤醒](RTC-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；RTC源LSI/LSE、实际分频D、闹钟计数N，Stop0/Stop1固定事件/WFE、核对本次来源后恢复完成，Standby按原启动续测；不加精度/严格时延判限，编码/宽度及实现另落实 |
| IWDG-WAKE-001 | [IWDG低功耗退出与复位续测](IWDG-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；仅分频D/重载R、固定LSI/复位退出，早期延长喂狗/本次阶段来源核对后恢复，不重下载重发、不自动改生产选项或新增精确超时判限；宽度及产品证据另落实 |
| RTC-FUNC-001 | [Run下RTC计数及事件/中断](RTC-FUNC-001.md) | confirmed v1.0.0；430已接11/00..03，LSI溢出/LSE秒事件/HSE128两组闹钟及真实IRQ，HSE PF1/LSE PD13均ATE旁路；主机故障注入、BKP回归、四目标构建/镜像检查通过（2026-10-26），无芯片/ATE实测，见RTC_TEST |
| FLASH-HF-001 | [CPU高频擦写读](FLASH-HF-001.md) | 入口0x1A已确认；confirmed v1.0.1（2026-10-19）；集合选择/Bank0代码常量、末sector擦除全FF检查/固定表逐页写满/顺序全区比较，首错诊断且保留SWD，不加图形或随机读轮次；430参数/接口及实现待落实 |
| FLASH-RWW-001 | [跨Bank读写并行](FLASH-RWW-001.md) | 入口0x1B已确认；confirmed v1.0.1（2026-10-21）；集合末sector单轮擦写，Bank0 DATA/SRAM比较，擦除及每页编程至少一个前后BSY有效样本，覆盖不足独立诊断、Bank1全区校验、首错保留SWD；430条件/缓存顺序/时限及接口待适配 |
| VBKP-RESET-001 | [备份寄存器及备份域复位清零](VBKP-RESET-001.md) | confirmed v1.0.1；430已接13/01..03，03为55写读/BDRST/恢复访问后只读全0，旧02不复位不写数据；主机故障注入、四目标构建/镜像检查通过（2026-10-26），无芯片/ATE实测，见BKP_TEST |
| EXTI-IRQ-001 | [输入边沿与中断路径](EXTI-IRQ-001.md) | draft；420已有集合0x14/数量+引脚列表、每IRQ组一脚/上升沿；建议保留范围，430映射/刺激交接/超时及诊断待确认 |
| IWDG-RESET-001 | [软件/硬件看门狗及复位阶段](IWDG-RESET-001.md) | confirmed v1.0.0；430已接15/04软件HH及03硬件POR/自动复位/恢复编程LH/再POR，按RM读旧加载值、启动优先取证及阶段/原因消费；主机故障注入、原RTC/BKP及四结果口回归、四目标构建/镜像检查通过（2026-10-26），无实机/ATE实测 |
| LPTIM-001 | [计数、中断及是否包含低功耗唤醒](LPTIM-001.md) | draft；420已有集合0x16/启动字节、LSI单次计数/ARRM中断；建议保留基础范围并补超时/诊断，Stop唤醒另议，430数值待适配 |
| RCC-DIV-001 | [系统/总线分频及旧RCC控制项边界](RCC-DIV-001.md) | draft方法；2026-11-02 V01_03双时序连续RCC获用户通过，低HCLK访问/恢复用TS3=50kHz，INIT及高速TS2=500kHz。保留marker/全部比较，42.808ms；不扩展为全温压/任意SWCLK或确定WAIT证据 |
| PVD-001 | [阈值及扫压状态观察](PVD-001.md) | draft；2026-10-21确认保留全封装SWD烧录脚HH/LL输出、ATE测电平；撤下逐点读寄存器/独立OUT方案，运行期读SRAM不可保证，档位/限值及430配置待适配 |
| ADC-FUNC-001 | [单端、差分、多ADC及内部通道](ADC-FUNC-001.md) | PCD009[ADC适配及现场反馈](PCD009-ADC-AVG10-20261125.md)：V01_09连跑交接主动放电候选，PE保持至放电后；保留HSE/LSE和ADC32/64判限，仅PRG编译通过待ATE，根因未实测；PCD102原draft：V01_05实际集合14bit DMA→SRAM已接，08帧/N1..16，头20006000/样本20006040，保留SWD无HH；27外部+3差分，ARM90成功21故障及原有回归通过，未ATE。8MHz联调，内部源/ADC1+3/正式64与16MHz条件待完成 |
| OPA-FUNC-001 | [OPA跟随及PGA功能测量](OPA-FUNC-001.md) | draft v0.2.0；2026-10-30用户确认差分五档，PCD102跟随/单端五档/差分五档四实例VP0/VN0共12PAT（INIT一次3.942ms，模式各3.010ms），位流/132组转换及12路映射检查通过，未机台实测；SWD主用/固件备选、offset归ATE；其他MUX及差分限值仍待落实 |
| COMP-FUNC-001 | [比较器通道及窗口功能](COMP-FUNC-001.md) | 入口0x19已确认；draft；2026-11-23 CP3/FT V01_13已接入发送选择的78外部组合/26OUT，构建及13套软件回归通过，待ATE。2026-11-02固定SWD外部包仍独立；高速双向≤100ns既定，内部源/共享INN/窗口映射仍待核实 |
| COMP-WAKE-001 | [COMP低功耗唤醒](COMP-WAKE-001.md) | confirmed v1.0.0（2026-10-23）；复用实例/INP/INM及必要内部源，固定0→1事件唤醒、无需外部OUT，返回核对恢复后报告；不改独立COMP输出/速度，具体宽度和430证据另落实 |
| DAC-OUT-001 | [DAC外部输出测量](DAC-OUT-001.md) | draft；2026-11-23用户指定按RM，CP3/FT V01_14已接17五参数/EXTCH00共享输出/38码点，构建及14套软件回归通过，待ATE确认PAD/模拟。正常测压不自动Trim；独立SWD正式模式未随集合完成 |
| DAC-TRIM-001 | [DAC自动校准](DAC-TRIM-001.md) | pending（用户要求，2026-10-20）；用户报告已有CPU自动校准流程，实际版本待后续提供/复核，不另造算法或以候选替代 |
| IO-FILTER-SWD-001 | [NRZ两时序的IO/IIC脚滤波SWD](IO-FILTER-SWD-001.md) | draft v1.1.0；PCD009主流程用户报告通过，当前冻结入口及关键ACK/时钟排列见卡；未扩展CHECK、全温压与裕量结论 |
| IO-SWD-001 | [IO Leakage、RPU/RPD、VOL/VOH、VIL/VIH执行边界](IO-SWD-001.md) | draft；四类仅SWD，2026-11-02用户报告当前IO整体通过；先读IO联调提醒，产品反馈与通用方法状态分开登记 |
| IO-LEAK-001 | [IO模拟状态漏电测量](IO-LEAK-001.md) | draft；PF7旧版POR假设遗漏已定位，提供V01_01显式F配置；2026-11-02用户报告当前IO整体通过；详细温压/最终机台哈希未提供 |
| IO-PULL-001 | [上拉/下拉电阻量测](IO-PULL-001.md) | draft；RPU01/RPD10已定，2026-11-02用户报告当前IO整体通过；PE7现象关闭，细分原因未披露，不登记器件缺陷 |
| IO-LEVEL-001 | [推挽高/低电平负载量测](IO-LEVEL-001.md) | draft；86脚实际PAT完整，VOL→VOH的PDCL交接获用户确认；当前IO整体通过，DC6..11现象关闭但不擅自补Chroma根因 |
| IO-INPUT-001 | [完整GPIO IDR的H/L/X比较](IO-INPUT-001.md) | draft；两份H/L检查、未测X的方案保持；2026-11-02用户报告当前IO整体通过，不扩展为额外封装/温压矩阵验证 |
| VREFBUF-001 | [VREFBUF Precheck、Trim及Check分工](VREFBUF-001.md) | 暂缓（用户要求，2026-10-21）；当前无独立测试需求，有需求再讨论，不安排固件/PAT；不影响DAC/ADC/COMP需要的参考源配置 |

失败记录交Agent分析时使用[诊断分析流程](diagnostic-analysis.md)，按实际固件/码表版本及原始ATE数据解码，不以当前标准已确认冒充相应固件已有打点。

PCD102 PVD唤醒：2026-10-23用户明确“PVD唤醒不用了，暂时没用上”，本轮暂缓该唤醒分支的讨论/开发及新增PAT；PVD来源06保留，不标成硬件不支持。原PVD-001阈值/扫压与烧录脚状态输出规则保持。

PCD102 Flash SWD范围更新（2026-11-23）：用户明确“Flash SWD不需要”。普通SWD擦写读及verify_read均移出本轮待办，不再因SPEC或SWD流程表中存在而列为漏项或安排开发。此决定只针对Flash SWD测试，不撤销既定CPU高频Flash/RWW固件或调试只读PAT。

PCD102本轮明确排除的新增生产测试组（2026-10-21）：

- 1 HVS及PWR DELTA；2 SCAN/IDDQ；3 Sealring；4 Open/Short；5 PSRAM BIST。
- 6 CP/Bake ID；7 Trim数据校验/VT/rewrite；8 Bootloader写入检查。
- 9 Flash宏专项（模拟参数/图形/Margin/Disturb/Redundancy等）；10 其余模拟/时钟Trim/Verify。

用户明确“1 2 3 4 5 6 7 8 9 10 都不需要”，故以上不是本轮待办，不继续追问或新增CPU、SWD/PAT实现。保留原资料作追溯，不推定外部实际流程/验证情况。第9/10组不包括已讨论的CPU高频Flash/RWW、HSI Trim/Clock Check或ADC/OPA/COMP/DAC功能及所需参考源配置；它们按各自决定继续。DAC Trim、VREFBUF独立项仍按原记录暂缓。

PCD102范围排除：2026-10-21用户明确“MBIST有单独的测试，这个不用管”。SRAM硬件MBIST交现有独立测试负责，本轮不继续讨论/适配、不新增固件执行体或PAT，也不以CPU读写代替硬件MBIST。已讨论的SRAM-RUN-001与SRAM-RET-001仍保留。其他新增生产组的排除依据为用户随后对上述10组的明确决定，不从MBIST推断。

确认新标准时：先完成标准卡并记录确认依据，再将目录链接指向该卡并更新方法状态。记录产品适配和实测结论时不要将未确认的其他项目顺带升级。
