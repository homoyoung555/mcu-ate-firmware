# PCD102 CP3/FT V01_02：09/12兼容接入

日期2026-10-30；开发候选，无本HEX芯片/ATE实测。基于[V01_01](PCD102-CP3-FT-PVD-V01_01.md)，未扩大PVD/PLL争议能力或修复IWDG。

工程：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/V01_02_20261030`。
HEX `PCD102_CP3_FT_V01_02.hex` SHA256 `ec4a80a9572b51a77feed00bb48a3a8e4cb8205ec7eef5e479ba69bb64805307`。
AXF SHA256 `febce4404ce77bba258d69b409e182b8da79002a99c32144486732896e2f3910`。
Keil ARM6.7全量21源0错0警告；HEX/AXF30360字节一致，真实SRAM1边界与8IRQ向量核对通过。

## 接口与范围

原420实际参考`Legacy/CASE/CLK_CHECK.c::HSI_TEST_FRE`、`RCC.c::RCC2_TEST`及README。
09仅加参数适配：01/02/03/04分别HSI8/16/24/48；本项内每档一个字节，连续接收。
12沿HPRE、PPRE1、PPRE2、输出选择四字段；输出01/02/03=HCLK/PCLK1/PCLK2，HSI48作系统源。
两者共用18 clock_loop/prepare_source/configure_output，不另建平行测频核心；逻辑诊断仍18SS3100，没有最终HH。
当前产品统一PA8/128，不能沿旧420的PA4。PA8与FT触发冲突拒绝。旧12的/1别名归一化，超位宽非法值拒绝。
12真实分频保持到ATE结束测量；单点流程测完可复位。连续时按用户已确认H5ms/L、低200us恢复，再接下一组四字段。
18仍是八字段，09仍是一字段，未增加全局项目热切换。各档2ms为候选测前预算，不是硬件最短保证。
旧0A与10控制/CSS仍未接入；不因09/12完成就宣称RCC全部完成。

## 回归与冲突决定

实际AXF的compat_regression执行FT公共接入、连续HSI、三总线最大分频、恢复后四字段、缺帧/非法值/短握手/资源冲突，检查09/12不写PLLCFGR1、不发布32完成或最终HH。
arm_regression和pvd_regression重新通过；模型中的寄存器/传输不证明ATE波形、硅片模拟能力或最短时间。
用户要求“有资料冲突的先不写”，并由用户找设计确认；当前设计清单含COMP/DAC/PVD/WKUP/Standby/PLL/ADC，2026-10-30补LPTIM EXTI24/26。
LPTIM SDK唤醒宏仍24，RM表为26；已用26的Run候选与模型不证明Stop路由，新增唤醒暂缓。
设计清单：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/设计确认清单_20261029.txt`。
IWDG仍UNRESOLVED；冻结CP1/SRAM与前两批候选均保留。
