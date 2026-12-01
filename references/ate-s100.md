# S100 ATE代码编写

用于S100测试PLAN、PRG增补、SD资源调用、TIM/PRJ接入、测量及DAQ取数。先读[共用编写指南](ate-code-authoring.md)，从[示例索引](ate-code-examples.md)选择COMP、ADC或测频参考。按S100当前工程语法编写，不把Chroma API名称逐个改名当作迁移完成。

## 工程与资源

现有示例使用`.prg`中的`@@PLAN`/`@@END_PLAN`、公共`CALL_MACRO`及`CONDITION/IF_FAIL/REJECT_BIN`；`.prj`登记资源与引脚组，`.sd`提供向量/标签，`.tim`与`.hed`决定时序和引脚顺序。实际工程可有不同组织，优先保留当前基线。

增补PLAN时一起核对全局变量、`START_UP`、执行计划入口、PRJ资源及引脚组；有需要才补TIM/HED。完整PRG评审副本若缺原TIM/HED和其他旧资源，不称为可独立运行整包。单项调试也须满足原流程初始化的封装掩码等前提。

`RUN_PATTERN(resource:start,resource:end,次数,时序)`的资源、标签大小写、引脚列和时序要配对；同一SD可含多个CASE，不从整个文件START跑到END替代指定子段。SWD配置时序与COMP延迟等功能时序可不同，不因两者同为100ns就混用marker。

## 驱动、PPMU、测量

按现有工程使用`LOGIC_SET_DRV_LEVEL`、`LOGIC_DRIVE_PIN`、PPMU/PE连接及恢复接口。输入静态强驱可能盖过动态PAT，跑刺激PAT前按角色释放；固定模拟参考是否继续保持由本项方法决定。

测频示例用`LOGIC_TMU_STARTPIN/STOPPIN`、`LOGIC_TMU_SET_AND_START`和`LOGIC_TMU_MEAS_FREQ`。核对实际脚、边沿、阈值、平均次数、超时与目标/分频。源PLL、RCC配置放在真实PAT或固件路径，不能把TMU读到旧档频率判为新档通过。

`C_ASSIGN`、`C_ADD/SUB`、`C_COMPARE`、GB/GBX等沿本项目的Site存储和单位使用。例如COMP4参考示例按每Site实测电压作两点刺激；GB槽号及`1+1024*site`布局只是该工程约定，不推广为S100固定数据格式。

## DAQ取数与多Site

当前ADC示例的路径是`LOGIC_SET_AC_DATALOG`设置标签范围→`LOGIC_DAQ_TRANSFER_SETTING`按PTN_TRIG过滤→运行资源→`LOGIC_DAQ_DATA_READ`→逐Site读取`Sys_SW_BUFFER_DATA`。同一历史PRG的HSI Trim等项目另用`LOGIC_READ_LOG`，不能混淆两条接口的配置和取数参数。逐Site使用本工程`Sys_TEST_DIE`、`Sys_ActiveSite`等筛选；封装判断`checkPortBit`需与真实掩码对应，缺必测路径应显式报出，不能被跳过后算通过。

PCD009双ADC示例的现场修正是：连续设置`CAP_00`至`CAP_13_END`，按PTN_TRIG过滤读取448bit，拆28个16bit字，ADC2按实际反向顺序还原。差分类似读32bit。这些长度/反序仅适用于该资源；迁移先验证采集拍与原始字。

该示例连续窗口使用`AC_IGNORE_FAIL`，窗口内包含协议/状态比较拍，所以不能同时声称所有ACK/状态仍独立判定。新流程按其真实错误检测需要决定窗口与校验安排，不把整个PLAN静默设为忽略失败。

## COMP示例怎样使用

三封装V00_07可借鉴for+switch、公共FUNC按CASE调用、缺脚筛选、两点offset、双向延迟及窗口分段。两点卡限不输出真实offset测值；经OPA的参考路径要分清静态参考误差和动态响应。示例中的电压、100ns marker和两个人工设置标志是该候选前提，不直接变成其他产品的SPEC。

V00_08只更新配套SD及等待，没有新版整PRG；它基于用户单个D03资源10MHz通过的反馈，不能据此把整批COMP登记PASS。按用户实际通过的现场PRG合并，避免覆盖其他已修正项目。

## 接入与证据

沿用本机S100实际编译入口及资源引用，记录编译阶段、日志和缺失依赖；不凭文件存在认定已编译。当前索引中的COMP V00_07/V00_08及ADC增补均没有本次原生编译证据，局部用户反馈单独列明。交付时区分PLAN片段、完整评审副本与可独立运行工程。
