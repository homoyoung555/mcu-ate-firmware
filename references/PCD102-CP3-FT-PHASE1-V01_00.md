# PCD102 CP3/FT第一批调试候选 V01_00

日期：2026-10-29。用户要求按计划开发，明确CP3/FT主要架构沿用CP1，仅从FT取配置；CP1维持固定PD10/PC1独立线。本页记录产品实现，不把draft方法或候选参数自动升级为通用确认标准。

工程/交付：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/V01_00_20261029`；Keil为`Firmware/ATE_430_CP3_FT/MDK-ARM/PCD102_CP3_FT.uvprojx`，单目标`PCD102_CP3_FT`。同一HEX用于CP3/FT，FT起始48字节只读，PE3/PE5结果，不自动切PE7选项。根README_ATE含逐项完整发送、可选字节、外部动作和时序起点。

新增14 EXTI（原1x=A编码，每IRQ组一脚上升沿）、16 LPTIM Run（LSI /2、ARR30、旧启动字节兼容），18 Clock Check候选八字段：源/输入MHz/PLL倍数/输出脚/MCO分频码/HPRE/PPRE1/PPRE2。HSI四档、LSI、HSE/LSE旁路、HSI/HSE PLL、真实HCLK/PCLK1/PCLK2输出已接入；18参数为候选接口，旧09/0A/12兼容及10 RCC控制/CSS仍待开发。

RCC低频恢复已由用户确认复用原触发脚H5ms/L：测量期间保持真实分频且暂停收帧，ATE主动脉冲后撤下MCO、恢复总线/收帧时基，等回低再收下一组。首版软件检查脉冲剩余高至少1ms以拒绝普通短数据帧；ATE仍保证5ms。低后建议200us。其余Clock配置不额外握手，不引入全局END或项目热切换。

工程教训：复制CP1目标时逐文件Cads也带有固定配置/结果宏，必须与新目标统一，不能只改目标级Define；本候选所有编译单元明确FT读取/PE3PE5。私有ATE_Common撤下420 PA13/14排除，平台保护真实SWD。IOMUX v1.7.4与SDK HAL旧MCO脚表不一致，以当前表和已测PA8交叉核对；PD13从LSE输入切MCO前先释放LSE。F口只有0..8实际PAD，PF0为NRST。链接把普通变量/栈限制在真实SRAM1 32KB，诊断4B仍UNINIT。

验证：Keil ARM6.7全量20源文件0错误0警告；实际AXF机器码模型覆盖FT三组/DE优先/88 GPIO掩码、配置拒绝、EXTI重复/缺失IRQ、LPTIM同步/旧标志/无计满/无IRQ、MCO切档/超时、三总线真实分频与握手恢复。AXF/HEX29368字节一致，加载08000000..080072B8，诊断20000000四字节、SP200009F8，8个新增IRQ向量核对通过。传输和MMIO/IRQ调度由模型提供，不是逐周期中断时延或硅片证明。

HEX SHA256：`5c35a73b11a663c8db71eb6cb096dd15842994b7e255ede7ca4de6cb1e81cee4`。
AXF SHA256：`631f0c64efdbc85149f6df436849825c55c14874335271845b8971d8662fa9bf`。

尚无本HEX芯片/ATE实测，500us/200us普通间隔及新增各项等待均为调试起点，不继承CP1全温压/全组合结论。IWDG仍未解决，只有原32位封装的显式类型修正，不据此宣称硬件修好。COMP/DAC/PVD、HSI setup/独立Trim、其他合法唤醒及ADC/OPA备选继续追踪；不重开原排除/暂缓项目，独立SRAM保持原分区/保持域和零栈基线。

PLL字段复核采用当前寄存器列表RCC R36/R38/R40与SDK的PREDIV[17:16]/MUL[5:2]/SRC[0]，保留未定义位；RM94/103页VCO范围、5位MUL及POSTDIV为冲突来源，不据旧页改写当前字段。实际PLL频率仍须ATE测量。最新LSI/LSE生产不分频，当前04仅旁路，FT晶体分支待后续接入。
