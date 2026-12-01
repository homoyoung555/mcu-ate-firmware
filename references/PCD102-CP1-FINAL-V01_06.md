# PCD102 CP1冻结基线 V01_06（2026-11-18）

当前CP1优先使用本记录；[V01_03](PCD102-CP1-FINAL-V01_03.md)仅保留历史。独立SRAM仍单独交付。

- 正式包：`D:/Codex/KEIL/PCD102/01_正式交付/CP1_COLLECTION_FINAL_V01_06_20261118`及同名ZIP。
- 保留HEX名`CP1_IWDG_FIX_V01_06.hex`，SHA256 `6d26ab975debc9abf233d19716435ab66b799a2a1f0cbc6ed18e0d40b368282f`。
- AXF SHA256 `c8d1bb8ff04e615d97ce73ba5490eea89ab82ee08e6db532a0934e7a87ef2622`；冻结未重编，源码/二进制与实测候选一致。
- 用户依次反馈“下载错了”“好了，wakeup过了”“功耗和IWDG RUN 都过了的”“这一版本可以冻结”。当前wakeup、功耗、IWDG RUN登记为用户机台通过；撤回的PWR失败不能归为V01_06回归。
- 未提供逐源/模式/D/R、温压/site/次数矩阵和最终ATE项目/PAT源，不扩大覆盖；`01 15 03`硬件选项流程、独立SRAM V01_09没有本次通过确认。
- 工程：`Firmware/ATE_430_CP1_IWDG_FIX_V01_06_20261118/MDK-ARM/PCD102_ATE_430.uvprojx`，ARM6.7，目标`PCD102_ATE_430_CP_PD10_PC1`，既有构建0错0警告。

## 接口

CP1固定PD10/PC1，不读FT，PD7/8/9留给FBIST。单高L5ms/H5ms/L5ms；01后低500us、其他中间字节低200us，末帧先低再释放。独立SRAM双高不改。

纯功耗六字节：Normal RUN `01 0D 01 01 05 00/01`，192MHz/latency7；Boost `01 0D 01 02 05 00/01`，256MHz/latency9。末尾00/01为外设合法总线时钟OFF/ON，不启动外设功能；纯功耗没有HH。

IWDG RUN `01 15 04`。Stop1 IWDG `01 0D 02 01 80 02 03 01 00 00 08/80`；D256/R8或128，不加外设字节。调试参考等待300ms/2s不是此次确认的最短比较时间。复位等待中不外加复位/下载/握手。

## 修复和经验

V01_06只改IWDG/POWER源：RUN写PR后从错等RVU改为等PVU；POWER IWDG显式word访问；先CCCC启动、长准备周期、睡前提交真实D/R；BKP访问前补齐LSI/RTC门控并保留已有源，不BDRST清阶段。保留真实阶段和复位原因校验，不用软件复位或自动重试制造PASS。

独立诊断四模式获用户通过后，旧集合长周期仍FAIL，才合入这些修复。没有单项撤回对照，不能认定某一修改是唯一硅片根因；RUN原先已有word访问，不能用POWER半字访问解释全部RUN故障。

ATE加载PAT慢时优先一次下载多模式诊断、复用末字节切换；诊断表和生产表分开，诊断05不能直接发给集合。先核对实际下载版本，错误下载/错误PAT不能催生未取证固件补丁。

## 新授权

用户要求下一版新增Stop1、LSI内部定时LPTIM唤醒，加入现有0D/80 wakeup，测试说明接在IWDG之后，不增刺激脚。另开版本，不改V01_06。该授权更新了此前LPTIM不在本轮SPEC排期的范围，不自动确认其他LPTIM模式或资料冲突。

已交付V01_07候选：`D:/Codex/KEIL/PCD102/02_开发工程/集合固件/CP1_LPTIM_WAKE_V01_07_20261118`；HEX SHA256 `b61ba12c43874701137883f44324f80300d51855c552299a4d1c9ef7ddd58c45`。只改POWER源，0错误0警告；八档LPTIM分频、22类负向、原功耗/IWDG/Flash/RWW实际ARM回归通过。尚未机台实测，不替换当前冻结基线。

后续反馈（2026-11-18）：用户明确“好了LPTIM 过了”，已登记V01_07 LPTIM用户实测通过，替代上句交付时的待机台状态；未再次列出实际D/ARR/等待/温压/site，不把此前缩时建议自动记成采用值。原V01_07 HEX和ZIP保持不动，记录在`PCD102/99_过程记录/CP1_LPTIM_V01_07_用户通过记录_20261118.json`。

LPTIM帧：`01 0D 02 01 80 02 0A 01 01 01 02 01 03 FF`（实例1/内部类型1/LSI1/D2/ARRM1/ARR1023）。初始100ms比较HH，PC1不施加刺激；D/ARR可选范围及固定字段见包内README。按RM实际PDF204页明确的EXTI26直接输入，不沿旧SDK24；不设置该直接线的RTSR/FTSR/PR位。模型含WFI/IRQ注入，不证明真实低功耗驻留或最短时间。

## V01_08：IO唤醒时间候选

用户新增授权：另一个脚在睡前保持L，醒后立即H，由ATE卡时间，参照PY32F420 CP1。本地找到420实际uvprojx引用的POWER模式06（PA7唤醒，PC15睡前H/醒后L）；匹配的CP1计时PAT尚未找到，用户原PAT路径和T(µs)已询问但尚未提供。按用户明确要求反转为L→H，不宣称原PAT已核对或写死生产T。

候选：`D:/Codex/KEIL/PCD102/02_开发工程/集合固件/CP1_IO_WAKE_TIME_V01_08_20261118`；HEX SHA256 `585bdad184cf7bc81ae94511cb1a9d1153bacc1b0c7d1002f3c495a5849616a9`。只改POWER源；0错误0警告，IO first-STR及10类负向/原LPTIM、GPIO、IWDG、功耗、Flash/RWW实际ARM回归通过，新HEX待机台。

- 专用五字节`01 0D 02 01 06`，沿420已有POWER模式06字段；无外设尾字节，无引脚参数。固定Stop1/LPR/Normal，PC1上升沿输入，PD10计时输出，不增加第三根脚。
- 原`01 0D 02 01 80 02 01 21`功能GPIO路径保持原结果语义，避免提前计时H导致通用HH发布等待PD10回低而自锁。
- 发送后释放PD10、等5ms准备，比较PD10=L，再从PC1正式上升沿t0计时，于t0+T比较PD10=H；PC1高至少1ms且比较结束后释放。本计时项不判HH，PC1始终输入；PD10正常保持H直到下电。
- 最终ARM helper精确10字节`bff34f8f20bf01607047`：DSB/WFE/STR r1,[r0]/BX lr。r0/r1睡前已装载，醒后首条就是GPIO写，之后才检查来源及恢复MR/HSI。
- T在同一ATE PAT strobe中设置，不用毫秒软件WAIT代替。计量为输入边沿至输出边沿，包含硬件唤醒、首条写和pad延迟；模型不提供硅片微秒时限证据。新源码/镜像及参考路径哈希见包内Validation。

## V01_09：15us卡限与短脉冲纠正

用户随后明确“我的时间是us级的，卡的15us”，并质疑PC1至少1ms。V01_08的1ms是沿旧GPIO联调的保守保持建议，醒后读取PC1形成软件依赖，不是芯片最低脉宽。用户已要求停止查找旧420 PAT，不再查找或要求该文件作为验证前提。

当前计时候选：`D:/Codex/KEIL/PCD102/02_开发工程/集合固件/CP1_IO_WAKE_15US_V01_09_20261118`，HEX SHA256 `61d4432cdbbe3b69ec3c073ea3ea2f804e74d391edcf6b096d00e3d85c2dceff`。发送仍是`01 0D 02 01 06`，只换下载HEX；旧V01_08计时保持说明被本段替代。

RM13.2.2/13.2.3（实际PDF201..202页）明确纯EMR事件不置PR，不能简单把原GPIO事件路径改成读PR。本专用06同时开EXTI1 IMR锁存PR、EMR/WFE唤醒，EXTI1 NVIC关闭且PRIMASK屏蔽；清旧PR/pending后武装、睡前拒绝已经高/提前锁存沿，醒后首条STR后才读/消费PR，不再读PC1现电平。普通80 GPIO路径保持原语义。

ATE仍先准备5ms并确认PD10=L，从PC1正式上升沿起在15us比较PD10=H，比较后PC1可释放，不要求1ms。200ns周期只有drive/strobe同相位时75周期才准确15us；也可独立时间集P20us、drive0、strobe15us，下一向量释放。实际TIM未提供，不能声称已修改机台时序。

构建0错0警告；真实ARM验证高保持与脉冲已回低两正向、12类负向，确认醒后不读取PC1且first-STR机器码不变；原LPTIM/IWDG/功耗/Flash/RWW回归通过。模型不证明真实15us唤醒或pad响应，新HEX仍待ATE。
