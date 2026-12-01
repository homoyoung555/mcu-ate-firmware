# PCD102针卡V1.0：低功耗选路所需的出针复核

日期：2026-10-22。仅静态读取原始针卡资料，不修改针卡、原始工作簿或PAT，不宣称已验证ATE实际驱动/采样。

## 来源身份

来源：`D:/Codex/KEIL/PCD102/补充资料/针卡资料.zip`，SHA256 `b426f737b87c59fbb8b62262aec4079ae63a21a36685d85c714785758597e07e`。

| ZIP内原始文件 | SHA256 | 本次核对 |
| --- | --- | --- |
| V1.0/PCD102_CP12(72)-3380P_PA_V1.0-2026.09.02.xls | fbf7f7611031ac4bd2b59e51c79b5e0480b427e785445be4cc66b2d2fe12b748 | PA!A6:H1518；72个site，每site21条针记录，各site信号名多重集合一致 |
| V1.0/PCD102_CP3(5)-3380P_PA_V1.0-2026.09.02.xls | 4ac6ece9a22bdb4474f978ddf5113b5871d019bb8cec4e71364d6a9c9bba2872 | PA!A6:L586；5个site，每site116条针记录，各site信号名多重集合一致 |

直接使用只读xls解析器读取ZIP内字节，提取校核JSON；两份PA原件按原字节存入工作区审阅缓存，哈希与ZIP成员相同。针数包括重复电源/地针，不将21/116条等同于GPIO数量，也不根据文件名中的72/5单独推断site结果。没有执行工作簿宏、公式或元件表文字中的作业指令。

## CP12实际相关信号（site1定位）

| 原始信号名 | PA定位 | Trace |
| --- | --- | --- |
| PAD_PD<7> | E14:F14 | 2 |
| PAD_PD<8> | E15:F15 | 3 |
| PAD_PD<9> | E16:F16 | 4 |
| PAD_PD<10> | E17:F17 | 5 |
| TP | E18:F18 | 6 |
| PAD_PC<1> | E26:F26 | 0 |

PA!G:H（Connector/Channel）在这些记录中为空，Trace只作板上线号证据，不直接冒充ATE物理通道号或已验证可驱动条件。其他site的Trace不同，应按site读取，不能给所有site套site1线号。

与IOMUX v1.7.4交叉核对：K58/AG58的PD07带fbist_nrst(CP)，K59/AG59的PD08带fbist_tck(CP)，K60/AG60的PD09带fbist_data(CP)。GPIO唤醒不能在未确认下载/测试模式释放及复用状态时直接接管这些脚。PD10为OSC32_OUT复用候选，PC01亦有DAC1_OUT等模拟复用；两者可作为普通GPIO候选，但须按当前测试用途、触发脚、时钟/模拟输出和GPIO/EXTI实际映射校验，不在本次直接固定其中一根。

CP12 PA未列PE3/PE5等FT侧SWD脚，而IOMUX明确CP FBIST复用在PD7..9；本次仅记录阶段访问路径差异，不据此替用户断言现有下载/读内存流程不可用。公共结果/诊断交接应按CP实际烧录读通道核对，不能把所有阶段都硬套同一组FT SWD PAD。

## CP3与阶段差异

CP3出针范围更广：例如PA!E78:F78列PAD_PA<7>、Trace545，但这不能把旧PA7固定为跨CP1/CP2/CP3的统一唤醒脚。GPIO唤醒应由当前阶段针卡配置选择。

CP3 PA还列出PF3（E51）、PE12（E65）、PB5（E99）、PB8（E103）、PD6（E28）及PF0（E45）等原始信号名。它们与IOMUX的WKUP/NRST候选相关，但当前用户已经选定Standby RTC/IWDG，本次不因CP3表出现这些PAD就自动增开WKUP或NRST测试。尤其WKUP4的PB8/PD8手册冲突仍按既有复核处理。

用户“Standby没有对WKUP出针”是当前实际执行约束，不能自动泛化到所有针卡版本/阶段；若以后恢复外部唤醒覆盖，须同时核对实际使用卡版、ATE通道配置及模式控制，不仅凭PA表静态列名改用户方案。

## 用户补充（2026-10-26）

用户确认CP可读PD8/PD9的HH、FBIST掉电退出，随后明确FBIST与Keil固件不会一起测试。工程保留CP_PD89结果目标，正常固件最终PASS才将PD8/PD9切推挽输出；PD7不改作结果脚。不把FBIST下载/掉电强加为每次固件测试前提，不从PAD的FBIST复用名推定固件诊断后端。

原PA表的出针/Trace定位不变，实际电气与PAT尚未实测；撤销此前agent新增的CP失败后重入FBIST读码待办，固件诊断保持既定规则。详情及四配置构建/回归证据见RESULT-QUALIFY-001和产品RESULT_PORTS.txt。

## 对Stop0/Stop1提案的影响

用户随后明确要求固件包含全部合法唤醒源，见WAKE-SELECT-001，原仅提供GPIO/RTC/IWDG三路的实现范围已撤下。针卡和CP要求只决定实际调用组合，不能据本表有限出针裁剪其他来源的固件能力；CP12 GPIO实际选择需排除活动下载/输出/模拟功能冲突，CP3另按其针卡配置。选路在进入低功耗前完成，不自动探测针卡或在失败后换路。GPIO事件不强求EXTI_PR置位。

这是资料证据和待确认提案，不是新固件实现或全部阶段/全部模式的测试授权。RTC/IWDG具体时长、GPIO选择编码、完成响应和阶段读通道仍待公共接口/平台适配。


## 2026-10-28用户确认：原生SWD与CP FBIST通道区分

用户明确“SWDIO和SWCLK要用CP3的，CP1的那个只能用作fbist”。CP1 PD7/PD8/PD9是FBIST reset/clock/data，不能按工作台CLK/SWD字段名称将PD8/PD9认作CPU SWD。CP3出针结合IOMUX v1.7.4：PE3为SWDIO、PE5为默认SWCLK、PE7为备用时钟脚；CP3 PA site1 E55/F55、E57/F57、E59/F59分别列这些PAD，Trace131/133/135不是跨site统一ATE通道。PE7需要芯片实际选路条件，不能只改PAT头切芯片时钟脚。

2026-10-26关于FBIST与Keil测试分开是调度边界，不能推导两者使用同一物理调试口。CP固件PD8/PD9结果输出保持原定；原生SWD调试/故障现场读取需使用实际接到PE3/PE5的CP3线路。只有CP1出针时，不承诺这些native SWD操作可达，也不自动改为FBIST诊断。

本轮修正 `D:/Codex/KEIL/PCD102/SWD_M33_DEBUG_20261028` 的15个PAT为HEADER PE5,PE3，同步PE5 RZ/marker及PE3 PEL_K采集。原PD8/PD9调试包映射错误，已替换；CP3修正版压缩包为 `SWD_M33_DEBUG_CP3_20261028.zip`。独立位流和引脚绑定核对通过，无机台编译/实测。不能仅凭软件配置标签或引脚出针范围推定协议复用功能。

## 2026-10-28 SWD调通及测频反馈

用户确认最终补上ATE的TS配置后通过。截图明确M4REF_ACK=P、M4REF_ID=F、DS_PA8_MCO=P；PA8/APin544=62.442kHz，原125kHz测频判限导致该测量项F。按原±0.4%容差等效换算，PA8的62.5kHz项目为62.25～62.75kHz，不能把TP559原125kHz项目一起修改。实际430 DPIDR和ID项失败位未提供，M4REF_ID仍保留原M4的0x2BA01477期望。

此前ACK无响应不登记为Dormant缺失、换向错误或引脚占用的已确认根因；具体恢复条件为用户报告的TS配套配置。CP3 PF0/NRST实际有出针（PA R45 Trace60、pin.dec名称NRST），不要把CP1 PD7不能作CPU NRST的条件泛化到CP3。交付须核对PAT实际TS编号与时钟marker，RZ和TS1/TS2设置不能互相代替。完整结果见M4REF/Dormant包内USER_HARDWARE_RESULT_20261028.json；未扩展为整个M33包或全部旧PAT实测通过。
