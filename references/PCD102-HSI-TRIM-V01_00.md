# PCD102 HSI Trim V01_00独立候选，2026-11-02

用户最新明确：“根据PCD101一样就行，放到flash，然后ATE会去获取。开始写吧”。本版保存/交接已确定为Main Flash暂存，不再要求CPU写UID或待定的RAM交接；UID权限事实保持。
工程：`D:/Codex/KEIL/PCD102/02_开发工程/HSI_TRIM/PCD102_HSI_TRIM_V01_00_20261102/MDK-ARM/PCD102_HSI_TRIM.uvprojx`，目标PCD102_HSI_TRIM，ARM6.7。
完整包：HSI_TRIM/PCD102_HSI_TRIM_V01_00_20261102.zip；操作读工程根目录README_ATE.txt。
HEX SHA256：`c2dbdf577391bef1787f4b439373d17bf3052310821e6a1f1d2b6982b1afbd38`；AXF：`08e41c3088a72dbf0f6a1dd062fa0761b79667a11103dcdcb3e6ae35fc85f6a6`；ZIP：`81d2e1ff115e6524b13631d675ad1ce84dc13fbc80257e63e2e44de140aa7f6b`。

沿PCD101 V01_12实际工程的main/public：1kHz参考触发、80ms名义宽窗4000..20000、稳定5拍、511起点/256步长/10轮、单周期/最多3次过捕获尝试、实测最优及无新增残差卡控。下游Check仍独立验频。
430适配：FT DE自定义优先否则第一组中的唯一TIM1_CH1；无组选/命令/额外握手，组内其他脚不配置。七条IOMUX映射可选，示例PC5 AF2（旧PCD101 PA4不直接沿用）。最终PE3/PE5 HH，失败保留SWD，不提前驱动它们作FAIL。
保留430出厂TC及ABS高2位，只在低10位窗口沿指定算法搜索；没有将旧芯片bit11:10强制清零，也没有擅自改成全12位搜索。窗口/方向及温压可达性尚需硅片确认。48档HCLK/2、计数×2等价于旧测量/2并降低CPU频率；升频先设置Flash等待，前后检查HSIRDY。

Main Flash08010000/04/08/0C依次8/16/24/48MHz，四个32位字高16=0、低16完整TC4+ABS12。整个08010000..08011FFF的8KB扇区专用，链接加载镜像限前64KB，HEX无结果扇区；四档完成后才擦整扇区/查FF/写256B页（其余FF）并校验。完整编程控制链在SRAM，忙超时锁存诊断并停RAM；不用UID/FT/Option/Factory接口。RAM副本20002000，公共诊断20000000，TT1C/SS1..4，成功1C043200。

ATE先HH再读取，失败可能保留上次Flash数据。若用PE3/PE5原生SWD取数，先停止1kHz，再按已有NRST/连接下复位流程恢复SWD并停核，不能原地假定GPIO输出仍可连接；不重新下载或擦除结果。独立Flash数据掉电保持，无参考的重新上电不擦结果。
首轮仍沿参考从开始1kHz起300ms比较，未实测最短；理论约100ms量级，后续按实际候选与机台收敛。

软件证据：4个源含启动全量Keil0错0警；实际ARM从Reset_Handler经过C库scatter复制RAM函数再完成HH；四档/端点/候选黄金序列、七映射/DE、非零残差仍保存、参考/时钟/FT/种子和Flash错误、保存四字/填充字损坏检出，忙期间每条指令均在RAM。HEX/AXF、RAM、结果区隔离及RAM函数无外部BL检查通过。原PCD101未改动，13个旧发布身份不变。没有芯片下载/ATE验证，不把模型当模拟精度、实际Flash时序或量产验收。
