PCD009 S100 FT V01_01 更新（2026-11-04）

本次用户反馈双ADC已好，问题是ATE程序采集区间写法，按CAP_00到CAP_13_END一次连续设置即可。
双ADC：LOGIC_SET_AC_DATALOG(PT104_FT_DUAL_CAP:CAP_00,PT104_FT_DUAL_CAP:CAP_13_END,LOG_ENABLE_ALL,AC_IGNORE_FAIL);
仍按PTN_TRIG过滤，读448bit，拆28个16bit结果，ADC2反序还原CH号不变。
差分同类代码也改为CAP_00到CAP_01_END一次设置，读32bit；该项没有获得新的机台通过反馈。
连续窗口内含中间协议/状态比较拍，AC_IGNORE_FAIL沿现场DAQ做法；撤回旧版“只忽略数据拍、窗口内其他比较均保留独立判定”的描述。
本版同时带入此前INIT SWS bit[5:4]修正及V01_01 Excel，避免重新使用错误的旧INIT。
保留原始PRG/PRJ和V01_00快照，交付以本目录副本为准。未编译、未上机操作。
用户反馈仅登记本轮实际双ADC测试，不扩大到差分ADC、其他封装/site/温压矩阵。

PCD009 S100 FT 双ADC/差分ADC 增补 V01_01（2026-11-04）

足够编写本轮补充：原PRG已包含POWER_ON/OFF、LOGIC_SET_DRV_LEVEL/DRIVE_PIN施压、DAQ、LSB还原、GBX2判限、checkPortBit封装筛选、多site、Bin26；PRJ已定义8site和全部输入/SWD脚、DIFF_ADC_PPMU_GROUP。

文件使用
1. 原始两份文件保持未改。本目录的同名PRG/PRJ是已经插入补充代码的副本。
2. 也可只将01/02/03/04四个文本中的片段合入你现用工程，分别对应全局、START_UP、PLAN和PRJ。
3. 将5个PT104_FT_*.sd加入现有工程资源目录；本目录PRJ已登记文件名和ADC_DUAL_SWDP_GROUP。
4. 新PLAN放在原ADC2_VCC_Test后、ADC_AWG前。单端ADC及AWG内容保持原样，新增项沿用Bin26。
5. 现有TIMING_NAME和PATTERN_HEAD仍引用原.tim/.hed，以及其余原SD/SL/SR。提供的是增补副本，不是附齐旧资源的独立完整工程。
6. 当前目录没有对应.tim/.hed；写代码不受影响，但若需核对TS_500K的具体PA14/PA13边沿，可再提供.tim。按用户要求未编译。

与现有代码的衔接
新增仍沿用数字PE驱动输入电压，不擅自改成PPMU流程；施压后等待5ms，按现有POWER_ON/OFF收尾。
ADC1/2同步结果共448bit，拆成28个16bit；ADC2反序恢复真实CH号。差分共32bit，两路各16bit。
新增代码读全16bit，并拒绝无效bit和超过4095的原始字，不复制旧单端count<15的写法。
保留Sys_TEST_DIE、Sys_ActiveSite及checkPortBit筛选。差分要求一对两根脚都存在；未引出记录SKIP，不冒称覆盖通过。
新增判限沿此前FT表和SD配套矩阵±170；未更改原单端的较窄判限。
原ADC2名称/编号表CH5写PA10，但实际施压、PRJ分组和IOMUX是PB10；新增项目独立使用PB10映射，旧表未改。
DAQ按用户机台确认方式设置一次连续窗口：双ADC从CAP_00到CAP_13_END；差分从CAP_00到CAP_01_END，再以PTN_TRIG过滤。窗口内使用AC_IGNORE_FAIL，不宣称窗口内所有ACK/状态比较仍独立判定。

已核对但未编译/实测
原文件哈希保持一致；新增PLAN唯一、SD名称/采样标签/448与32bit数量一致，多site及反序拆分做了静态/主机数据检查。
差分SQ1/DIFSEL来自未验证旧参考，仍需机台确认真实选路和极性。
特别是本次原POWER_ON明确把VCC与VCCA都设为3.3V，SD配置ADC64MHz；与datasheet频率保证条件的差异已从原先待查供电变为明确的既有FT条件，未擅自改压或降频。共享慢通道2.5T同样按原FT条件保留。
TS_500K的实际tim文件以及S100 DAQ区间设置效果尚未机台验证。
