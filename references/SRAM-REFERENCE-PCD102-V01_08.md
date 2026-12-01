# PCD102 SRAM CP1：V01_08通过基线与适配依据

## 2026-11-02 当前Run频率要求：256MHz（V01_09待机台验证）

用户提供更新SPEC截图并明确“帮我改一下256M”：本产品当前Run图形写入和睡前回读改为HSI16MHz×PLL16、Boost、SYSCLK/HCLK256MHz，Flash latency9（10个时钟周期）。原本地XLSX的192MHz描述与新截图不同，以这次用户明确要求为准。
新交付：`D:/Codex/KEIL/PCD102/01_正式交付/SRAM_CP1_PD10_PC1_256M_V01_09_20261102`，主HEX为`SRAM_STANDBY_RTC_PD10_PC1_256M.hex`。
两目标Keil0错误/0警告；新回归逐次检查实际Run访问时PLL×16/Boost/latency9，分区、保持/故障及零栈检查通过。新256MHz尚无机台结果，不继承V01_08的192MHz通过结论。
醒后HSI8、RTC名义60ms、分段48KB、Standby仅SRAM3、PD10/PC1和LHLHL触发沿用已通过结构。
本轮只按明确请求修改频率和配套latency；截图新增随机数/March C+、DLPR档位和IO唤醒描述未在本轮替换旧流程，不宣称整张新SPEC已经覆盖。旧源码“默认0.8V”的注释不作为新截图所列DLPR档位已配置/实测的证据。
V01_09验证使用其`validation/validate_256m.py`；旧skill的V01_08回归针对192MHz原基线，不能原样用来确认新频点。V01_08资产保留为已通过结构基线，下文192MHz/已通过均为历史范围。

256MHz Standby HEX SHA256：`59b15aebe481f6de18d30bdedc3a7e3fca74a5f7c57ff45540b85bc436bd6954`。


日期：2026-10-29。用户在收到最终Standby RTC推荐HEX后回复“通了”，并要求将经验加入skill，后续Agent直接按正确方法实现。本页优先于2026-10-26旧交付及连续48KB的PT104迁移假设。

## 正确布局与模式范围

| Bank | CPU地址（含首末字节） | 容量 | 48KB目标配置 | Run | Stop1保持 | Standby保持 |
| --- | --- | --- | --- | --- | --- | --- |
| SRAM1 | 0x20000000..0x20007FFF | 32KB | 启用 | 全部 | 全部 | 不要求保持，不读 |
| SRAM2 | 0x20008000..0x2000FFFF | 32KB | 不启用 | 不访问 | 不访问 | 不访问 |
| SRAM3 | 0x20010000..0x20013FFF | 16KB | 启用 | 全部 | 全部 | 全部，RRS=1 |

依据均在`D:/Codex/KEIL/PCD102/03_芯片资料`：

- `PCD102 FLASH_ADDR_MAP_v0.1_update - 副本.xlsx`，`PCD102_CHIP_CFG!D9`：48KB=SRAM1 32KB+SRAM3 16KB，SRAM2不启用；80KB配置包含SRAM2。
- `PY32F430系列参考手册_V0.1.pdf`，表3-1，页45：上述Bank地址与别名。
- `PY32F430系列数据手册_V0.1.docx`，电源说明：Standby为VDDK域及SRAM3供电（RAM保持时）。早期RM正文中“SRAM1可保持”的表述与此不一致；用户明确确认Standby只有SRAM3生效，不能继续据旧段落要求SRAM1保持。
- `D:/Codex/KEIL/PCD102/04_参考例程/AE原始程序/PCD102.zip`内`SRAM_v01_00_CKB`及`CKBB`只测试0x20010000..0x20013FFF，说明明确Standby仅SRAM3；AE Stop例程测试SRAM1/2的64KB，不能直接当48KB配置的Stop覆盖。

实际芯片SRAM_SIZE读值未提供；以上是目标48KB布局，不将本次通过反推成配置位已读回。

## 后续本产品实现优先复用该基线

自包含工程、源码、两目标HEX、构建与指令证据已冻结在skill资产：
`assets/PCD102_SRAM_CP1_V01_08.zip`。
SHA256：`a4edec8aeafff97ac8fb5a4876dddc978c1e663437f16c8ac1225db0c786ebf1`。
使用前核对哈希，隔离解压；保留原已通过镜像，适配另建版本。

当前规范交付位置：`D:/Codex/KEIL/PCD102/01_正式交付/SRAM_CP1_PD10_PC1_FINAL_V01_08_20261029`。
2026-10-29仅整理目录，冻结包/ZIP/HEX不变；旧位置保留隐藏兼容入口。独立开发副本在`D:/Codex/KEIL/PCD102/02_开发工程/SRAM/Project`，后续修改不覆盖冻结包。
工程：`Project/MDK-ARM/PCD102_SRAM_CP1.uvprojx`。
共享源码：`Project/Src/sram_cp1_430.inc`。

| 目标/HEX | SHA256 | 证据 |
| --- | --- | --- |
| SRAM_STANDBY_RTC_PD10_PC1.hex | f882ba16d631ec7206ba15098aa5d3a44931ee94ee8268563dcee35b6c7a169f | 构建/指令模型通过；本轮用户报告通过 |
| SRAM_STOP1_RTC_PD10_PC1.hex | 7cf5aa54fc0adccd93898aa84718145e4e84b292273647ec65a7e3bbdb2ff47d | 构建/指令模型通过；本轮未单独报告机台结果 |

“通了”按上下文关联推荐的Standby HEX，不冒充机台加载哈希读回。未收到原始HH/电流/时长记录，温压、site与精确RTC误差未提供；不登记成全温压/功耗限值合格或Stop1实测通过。冻结包内的“待硬件验证”是交付时状态，后续用户结果在本页和外部结果记录登记，不改原HEX/ZIP。

## 当前已定条件及接口

- 独立固件，Reset_Handler→SystemInit汇编；无CRT、软件栈、SRAM全局/诊断字。向量SP=0x20008000，原SP末字仍参加Run/Stop测试。
- Run192MHz Boost。每个图形阶段遍历SRAM1再SRAM3，降序阶段反向遍历；每字7次写、7次读。保持原16字正反棋盘格，睡前回读全部48KB通过才进入低功耗。
- Standby在PWR_CR3（0x40007008）bit16置RRS=1，入睡前读回确认。醒后只比较SRAM3的4096字，不访问SRAM1/2；Stop1醒后比较两段共12288字。
- 退出后HSI8MHz读取：UID校准0x1FFF1A80，HSI_FS=00、HSIDIV/HCLK=/1、PLL关闭。该8MHz是用户最新要求，PT104现存源码醒后仍配PLL192，不能错误归因成参考自带8MHz。
- RTC使用LSI标称32768Hz；用户将约1秒缩为约60ms。D=983（PRL=982），ALR=1，约59.9975586ms；实际随LSI频差变化，200ms结果等待不是持时判限。
- 固定PD10触发，PD10/PC1结果；PD7/8/9保留给FBIST，不读FT测试配置。沿用已能触发的L→H→L→H→L，各段约5ms，最终两脚ATE高阻接收，200ms后读静态结果；HH才完整通过。
- Standby：LL早期/等待/睡眠，HL醒后证据通过但8MHz准备未完成，LH保持比较未完成/失败，HH完成。Stop1的时钟准备阶段为LL，完成准备后LH、全校验通过HH。阶段电平不是已测得首错地址。
- Standby按BKP阶段、SBF、复位与RTC证据从启动入口分流，跳过触发与重写；Stop1由RTC事件/WFE返回。不得改成普通main、重新写图形或假装从Standby的WFE后续跑。

## 本次失误要防止的回归

原V01_01至E版把“48KB”写成0x20000000..0x2000BFFF，漏掉实际SRAM3，并要求非保持的SRAM1在Standby后保持。旧模型也映射连续48KB并整段复制，掩盖了错误。因此降低读取频率并不能修复这个范围错误。
最初还使用集合单高脉冲触发独立双高握手，卡在WaitHigh1；原版漏清DBGMCU_CR1。以后先核对源/目标/ATE触发、映射与电源域，不能仅凭电流或LL连续发布定位版。
AE例程提供分区依据，但其中RRS宏用于CR1、CKBB醒后期望值/复位描述等存在不一致；按实际头文件和本产品已通过工程适配，不整包照搬。完整复核在基线包`validation/AE_SRAM_REVIEW_20261029.txt`。

## 可直接运行的机器码回归

skill内`scripts/pcd102_sram_regression.py`使用配套模型，接受解压后的发布目录，读取最终AXF、汇编listing、HEX及反汇编。依赖Python与Unicorn；当前环境已有依赖可用`--deps-root`指向其目录，不必联网重装。

```powershell
python -X utf8 <skill>/scripts/pcd102_sram_regression.py <隔离解压后的发布目录> --deps-root D:/Codex/KEIL/_codex_build/cp1_430_20261026/_emulator_deps
```

回归会写入指定副本的`validation/results.json`，勿以已冻结原目录作为输出。改源码后先重新构建两目标、更新对应listing/反汇编再测；旧AXF不能验证新源码。覆盖空洞不可访问、Standby丢SRAM1仅保SRAM3、各Bank首末字故障、睡前回读、RRS未生效、续测/时钟失败、醒后无写、零栈与HEX一致性。它仍不代替硅片实际电流/频率/时间测量。
