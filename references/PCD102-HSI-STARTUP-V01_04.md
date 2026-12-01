# PCD102 HSI setup V01_04软件修复候选

2026-11-01。用户追问新版修复后，另建V01_04，保留V01_03复核及旧HEX/ZIP。
路径：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/V01_04_20261101`。
完整包：同级`CP3_FT_HSI_SETUP_FIX_V01_04_20261101.zip`；实际机台操作读包内`HSI_SETUP_测试流程.txt`。
HEX SHA256：`e0bb7a7b1ccdd33f59879b86a64de5106f1655aa7819e032ae960d418ecd1a54`。
AXF SHA256：`98f6884d53d0e0b93f02d1f43d8e46bd1d2025e490e7e6178ddaa3fe0328766d`；ZIP SHA256：`fe378ce0d531f3d552288f3616e0c4188fb4d6d8b0e239125bb6a19b167d2496`。

## 软件修复与限制

- 用内部LSI驱动LPTIM /1连续计数，对照随系统时钟停止的TIM2 /8（1MHz）作停钟见证。无LPTIM中断/EXTI唤醒，不新增引脚或字节。LPTIM两次一致读取，TIM2读取包住低速读取区间。睡前约200us资格检查低速时基；醒后要求至少8个低速tick且4*low_delta>active_us+16等条件。提前事件消耗WFE但未停钟、即使人为延长活动时间也不能HH。
- 睡前参考预检查改为有限DMA保存，首5沿提交后判前4沿的3段；CPU不读CCR。预检后睡前重装，醒后不再重置取证数据。新C明确FileOption -O2。
- 取消原任意±4tick相位拒绝；不同tick按顺序定位。恰好同tick仍不能区分首沿先后，报覆盖错误，不跳过后挑晚窗口。不是已经修成所有相位无条件PASS。ATE建议固定参考下降后约2us给唤醒；现场验证后再调整。
- FT48字节、组选0F单容差字节保持；0C/10/14及80计数判限不变。候选仍先用末参数后1ms给唤醒、醒后200us读HH，未实测最短。停钟资格至少8个LSI计数约244us，是实现预算，不是新增SPEC周期判限。

## 证据与下一步

Keil ARM6.7全量22源0错误0警告，HEX/AXF Flash字节、向量/物理RAM/62编译输入核对。五套最终AXF回归通过：原phase1/compat/PVD、HSI故障/判限与独立推进参考的DMA预算。正常phase1..79通过，同tick拒绝；320个DMA案例包括1/2/4ticks指令成本及CPU200us延迟，属于软件敏感性模型，不是精确CPI/硅片证明。

LSI/LPTIM在Stop1继续计数依据RM实际p735；异步CNT两次一致读依据p734/p743；软件启动3低速周期依据p731，资料及摘录在Validation/hsi_startup_sources.json。
本HEX尚未机台实测，停钟见证不替代电源域电流确认；TIM3唤醒/参考同步器与DMA在Stop1恢复时的首物理沿覆盖仍需ATE验证。[HSI-STARTUP-001](HSI-STARTUP-001.md)方法draft保持，不登记量产通过。
冻结CP1/SRAM及旧CP3/FT共11项发布身份未变；IWDG仍未解决。只修SPEC的0F，不扩展其他争议项。
