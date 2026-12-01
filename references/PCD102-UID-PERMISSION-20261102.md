# PCD102/430 UID保存权限：2026-11-02资料核对

普通CPU和普通SWD均不能写/擦UID页1FFF1A00..1FFF1AFF，SM_LOCK=0也不开放。资料权限已明确，不再作为“CPU UID写入能力未知”来重复推迟核对，也不能因为内部SMKEYR/SMCR存在就自动认定可写。

- `PCD102 FLASH_ADDR_MAP_v0.1_update - 副本.xlsx`的Flash访问权限!J22:K23/O22:P23/S22:T23/X22:Y23均N，分别覆盖Main/非Main自举下CPU和SWD写擦。H/N/Q/W列读取Y。
- 同表C45:E54是SM用户/后门权限补充，UID E49=不可写，Factory config1 D52/E52也禁止；不是只限制普通HAL路径。
- FT第20/21行则分别允许SM_LOCK0写擦/禁止SM_LOCK1写擦，不能拿FT页写权限代替UID。
- Memory addr map!B90/B91/B93/B94的HSI四档1A80/84/8C/90落UID页。B199的1E20为Factory config1加载字，需Trim/反码，不能用CPU写UID结论之外的另一普通路径直接更新。
- 参考手册实际p52 UID范围，p55第4.4用户不能改变唯一标识，与权限表一致；完整校准布局按产品地址表。

已实际解析FPGA示例`liudengquan/Projects/Flash/BOOT_FLASH/MDK-ARM/Project.uvprojx`：引用的`../Src/testcase10_info_writepermission.c`的确有UID_BASE和System_Program，但整项受FLASH_TEST_10_INFO_WRITEPERM_F控制，实际Projects/Flash/config.h第18行=0U，main调用也屏蔽。不能用该数组/函数存在宣称UID写成功。未为核对启用、编译、烧录、写擦任何芯片。

HSI Trim后续可继续适配测量/搜索/运行Trim；永久保存需确定有权限的制造/FBIST通路及回读校验。SPEC要求写入不授予CPU权限；结果暂存RAM再交ATE生产写入仅是待确认交接方案，不在本次自动冻结。PCD101 V01_12写08010000 Main Flash不能作为430 UID写法迁移。不改变现有FT48字节/CPU只读分工、已交付HEX或方法状态。

完整核对和文件哈希：`D:/Codex/KEIL/PCD102/99_过程记录/UID写入权限核对_20261102.txt`及`UID写入权限来源身份_20261102.json`。原始资料在PCD102/03_芯片资料。结论为资料核对，没有芯片写入实测；量产FBIST专用编程实现/权限不据此冒称已经验证。
