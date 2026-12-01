# PT104 SRAM Standby / NRST参考审阅

2026-10-29 SRAM重要更正：PCD102当前48KB并非连续地址，Standby仅SRAM3保持；优先使用[已通过V01_08基线](SRAM-REFERENCE-PCD102-V01_08.md)并读[迁移检查](SRAM-PORTING-001.md)。本文件的旧产品/旧交付/早期手册描述保留作历史，不能代替当前SRAM布局和保持域；旧约1秒由本轮用户改为约60ms。

日期：2026-10-19
用户输入：`D:/Codex/KEIL/SRAM/PT104`，用户说明是之前做好的STANDBY、NRST唤醒示例，并明确SRAM测试不用公共诊断地址。

## 文件与证据身份

- `Src/system_py32f420.c`：SHA256 `f1f4217d511803b1c54b5e074d5bb8523de864e4980964df3ed9f5bd76875695`。
- `MDK-ARM/startup_py32f420xx.s`：SHA256 `664d202e86fcf089a8bdeaf3a2dc76c60bf035c0bac918c8bcb1598a405a306e`。
- `readme.txt`：SHA256 `1482fa9521a2766a52229c2b3d54d0934d7c1bee67355f379099e9d3b839c28e`。
- 目录HEX：SHA256 `d45727eb5db2176860988da537791c3ebafec05b748d50ee092603802a8d7500`。README明确旧HEX/AXF未更新，不能作为当前NRST源码已构建或实测的证据。

工程为PY32F420xC/Cortex-M4/ARMCC5，430为Cortex-M33，不能直接复用旧启动文件。实际测试主体在SystemInit，main.c只有空循环。

## 源码实际路径

1. `system_py32f420.c:133..174`：复位进入SystemInit，配置HSI16MHz，不写SystemCoreClock；SysTick无中断轮询名义50ms给烧录连接留窗口。随后禁普通IRQ，读SBF；非Standby路径才等待PA13的0→1→0→1，Standby路径跳过握手。窗口每次复位都有，包含NRST唤醒。
2. `175..200`：配置HSI16MHz×PLL12，目标192MHz并确认SWS。SBF有效时要求PINRSTF且排除若干非预期内部复位标志，直接跳SRAM_WAKE_CHECK，不重新写图形。
3. `201..241`：冷启动路径测0x20000000..0x2000BFFF共48KB/12288个32位字，依次全写0、正向读0写1、正向读1写0、逆向读0写1、逆向读1写0、正向读0。
4. `242..359`：每16字块，前8字55/AA交替、后8字反相；先写正图形，逐字检查并写反图形，再检查反图形。最终保留反图形。此序列比初轮提出的四次独立填充/读回更具体，不自行简化替换；不将逻辑棋盘格名称当成已证明430物理宏阵列布局。
5. `363..391`：PA11只作结果脚，关闭对应EXTI事件/中断及唤醒；RRS保持SRAM，切回HSI并关闭PLL/HSE，设置Standby，清旧标志、DSB/ISB后WFI。若WFI直接返回则FAIL。192MHz只用于睡前/唤醒后的活动检查，Standby中没有运行SYSCLK。
6. 保持供电，由ATE拉NRST。Reset_Handler再次调用SystemInit，硬件SBF及复位原因分流到`393..420`，逐字比对原反图形；校验通过后才清待机标志并输出PASS。不是从WFI之后继续C函数，也不以SRAM魔数识别阶段。
7. PASS/FAIL函数驱动PA13/PA11，11=PASS、01=FAIL，并保持；PA11未成为有效结果状态不能被当作PASS。样例接口不包含公共4字节诊断读回。

## 保持现场的关键条件

- Reset_Handler在SystemInit后虽然有到__main的指令，但测试路径在SystemInit/PASS/FAIL中不返回；校验前不能运行运行库清零或复制RW/ZI。
- Output/Project.sct含UNINIT，但uvprojx散装文件字段指向Objects/Project.sct且自动生成设置需实际构建核对，不能仅凭旁边的Output散装文件断言本次构建已用它。
- 源码要求SystemInit及结果函数无栈读写；C局部变量及函数调用是否实际压栈由编译结果决定。未生成新反汇编之前不认定零栈成立。普通IRQ已屏蔽，NMI/HardFault仍可能异常入栈污染被测区。
- 唤醒校验前不能写公共BOOT/阶段码、通信全局变量或其他SRAM标记。保持测试期间不能掉电、重新下载或由调试器改SRAM。

## ATE接口与目录中的差异

当前README按源码说明：冷启动释放复位至少约60ms后，PA13给0/1/0/1，各段可保持5ms，随后高阻；PA11高阻。初始等待400ms，实际用电流确认已进Standby，再保持供电、NRST低1ms后释放。唤醒后无需重新握手，仍先经过名义50ms入口窗口，再出结果。这里的数字属于参考产品，不是430已冻结的ATE预算。

`SRAM_V02_07_CKB.txt`仍写STOP/LPR、PA11唤醒及不同握手，与当前源码和README不一致；本轮以实际源码解释NRST路径，保留此冲突记录，不按旧短说明生成ATE动作。仅固定等待不能单独证明真正进入Standby。

## 本次验证边界与430适配

已读取并运行目录自带的纯本地检查脚本`verify_standby.py`，结果：源码流程、Standby设置、48KB图形映射及393216个单bit图形模型检查通过；脚本同时明确未验证新ARMCC二进制、零栈机器码或物理NRST保持。本次未重新构建、下载、修改示例或操作硬件。脚本的单bit模型不是对真实SRAM器件或机器码注错的验证。

430适配需核对真实容量/物理分区、棋盘格地址组织、MR/保持电压、PLL/Flash安全条件、Standby保持使能、NRST退出时SRAM与SBF/复位标志的保留、M33启动/编译器行为、结果引脚及ATE时序。Stop1或其他唤醒覆盖按SPEC另行记录，不因当前NRST示例而自动删除。
