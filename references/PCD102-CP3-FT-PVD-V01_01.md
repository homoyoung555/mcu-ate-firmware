# PCD102 CP3/FT V01_01：PVD实现与适配缺口

日期：2026-10-29。状态：开发候选，Keil与实际ARM模型通过，无本HEX芯片/ATE证据。
这条记录是产品实现证据，不将PVD整卡或模拟限值改成confirmed。

## 交付及身份

- 工程：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/V01_01_20261029`。
- 根HEX：`PCD102_CP3_FT_V01_01.hex`，SHA256 `8e563c0f57b81876c86e755a57c5e1b65b0329312b4bcab84941adb29ae1801b`。
- Keil链接AXF SHA256 `772afd1777935f790a38e7bd7f9ad0ca6ccba9b9453012afc7fa7ac61e7c7a84`。
- 基于[第一批V01_00](PCD102-CP3-FT-PHASE1-V01_00.md)，FT只读、PE3/PE5路由、14/16/18及RCC恢复保持；冻结CP1/SRAM及V01_00不覆盖。

## PVD已实现的候选接口

沿用原组选、0E项目和一个档位字节，合法01..07；初次完整例`01 0E 01`。
01后500us，其余字节200us；末档位帧后首轮1ms再开始观测，内部初次使能100us。
这两个PVD时间是候选预算，不是已验证建立时间或全温压最短保证。

PWR CR2 PVDE[0]/PVDT[3:1]及滤波[11:8]；SR PVDO[22]。关闭数字滤波、保留其他配置位。
PVDO=1持续PE3/PE5 HH，PVDO=0持续LL；ATE扫压按产品模拟SPEC判限，绝不是CPU最终PASS。
先按当前PVDO预装输出，再接管实际SWD烧录脚；配置失败前不接管。
正常观察前诊断`0x0E档位3100`，不发布32完成码。输出期不保证无复位SWD读诊断，遵循用户明确选择的例外。
一档配置后持续观察，换档需NRST后完整握手/组选/0E/档位；未增加独立OUT或恢复命令。

旧420的SYSCFG CFGR2 bit2是不可逆PVDL，不是普通使能。新实现不写锁；已有锁报09，读回不符05，稳定计时器故障03，非法参数01。
寄存器列表旧电压与SDK注释冲突，固件只暴露码，不指定量产电压Target/限值或擅定档数组合。
降压进入CPU/BOR复位范围时，输出消失不能当正常阈值翻转。

## 验证范围

Keil ARM6.7全量21编译源0错误0警告；HEX/AXF 29856字节一致，RAM限制真实SRAM1，8个IRQ向量正确。
`Validation/pvd_regression.json`执行此AXF：全部1..7档、初始PVDO0/1和动态LL/HH、滤波关闭、位保留、PVDL未写、非法值/锁/写失败/时钟/停计时器路径。
`arm_regression.json`重新通过上一批FT/EXTI/LPTIM/Clock/RCC恢复；传输及MMIO是模型，不证明模拟电压、波形或最短时延。
IWDG仍UNRESOLVED，不继承CP1或其他HEX的实测范围。

## COMP/DAC当前不能静默选旧映射

IOMUX v1.7.4将COMP1_VINP0放PD5，寄存器表/旧RM/SDK的选择码0却写PC2；每实例三外部正输入与旧偶数COMP内部OPA描述不一致。
窗口bit19及SDK附加bit20与六实例连接也未对齐，不能从PAD后缀推断CSR编码。
DAC IOMUX只有PC1 DAC1_OUT、PC0 DAC2_OUT；DAC_OC EXTCH[10:9]的三个外部名称与表中重复码不能证明PC1/PC0对应值。
已查当前资料、级联、FPGA及AE参考；现有寄存器/数据读写示例不提供实际模拟MUX证明。
已向用户请求新版COMP输入/窗口选择码和DAC EXTCH外部映射/AE代码路径；本版19/17不假实现。
