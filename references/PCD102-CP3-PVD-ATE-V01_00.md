# PCD102 CP3 PVD ATE四点法候选 V01_00

2026-11-24用户要求写PVD的ATE代码，并指定生成器有参考。已复核当前V0.8母本PVD!A4:H17、FLOW229与生成器`analog_sweep.py`、`core/pvd_test.py`、`chroma/pvd_test_renderer.py`，交付直接替换Chroma函数；没有修改生成器、母本或固件。

- 目录：`D:/Codex/KEIL/PCD102/02_开发工程/CP3_FT共用/ATE_PVD_V01_00_20261124`。代码`Pvd_Test_直接替换.txt`，接入说明`README_怎么替换和运行.txt`，同级ZIP `CP3_PVD_ATE_V01_00_20261124.zip`。
- 现有回导入口DE/0F不匹配集合：按当前V14改为`01 0E level`；结果由PD9/PD8改PE3/PE5，触发PAT默认PA0、TS1=200ns，与FT1904=48000000对应。另附只改HEADER的PD10触发版本，不能两套同名同时加载。
- 保留母本7档及30mV内缩：P1=down.max-guard，P2=down.min+guard，P3=up.min+guard，P4=up.max-guard；比较LL/HH/HH/LL。每档独立上下电，四点间连续供电/固件运行，不插复位。它是四点窗口资格检查，不是精确测出翻转电压。
- 专用`PVD_POWER_STEP`跟随原VCC6/VCC_QSPI/VREFP/VCCA电源和比较电平，去掉原通用宏中的RST_LVL/重复继电器与PIN_MODE切换，不改变原公共宏及其他项目。保留逐路2ms、LEVELS3ms和末10ms建立预算，不宣称最短。
- 进入码补01后500µs、0E后200µs、档位后1ms。现有生成器PVD渲染器只支持进入码/四点，没有自动补这些微秒等待；只改FLOW.step=HL-1-14-X与meas pin=PE3+PE5不足以保留完整修正。再次自动生成会覆盖直接代码，应单独适配生成器后再交付可重生成版，不能用表格填过就宣称已生效。
- 原PAT资源可继续用；三个SPM/标签、实际1010/MSB/帧尾和四点顺序已核对，7档×4状态经真实V14 AXF映射到GPIOE通过。PVDO及物理阈值为模型，原表电压未在本次重新获得设计确认。只测1/7可启用代码中的case过滤，原SPEC正文三档/备注两档差异不因本包自动裁定。
- 本机未找到deccmp/patcmp/plncmp可执行文件，CRAFT DEC/PAT/PLN未编译，尚无机台实测；数字/ARM配对检查通过不是机台编译或模拟PASS。交付状态及文件已挂工作台`CP3:B46`的固件侧，原固件build/software通过不扩展为新ATE编译通过。
