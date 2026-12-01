# Chroma ATE代码编写

用于Chroma测试函数、PLN增补、PAT调用、测量与取数适配。先读[共用编写指南](ate-code-authoring.md)，按[示例索引](ate-code-examples.md)选择相关代码。下列符号来自现有工程；具体参数签名与含义以本次工程/SDK为准。

## 工程接口

常见资源为`.pln`、`.dec`、`.pat`。从实际DEC及PLN找到物理引脚/仪器通道、引脚组、Site分组、已有电平组与时序，不通过CPU GPIO名推定ATE资源号。

沿用本工程`TEST_PRO`/测试函数、`POWER_ON/OFF`、`TEST_NUM`/`DATALOG_MSG`及Bin组织。同一函数名称可能有注释掉的旧实现，应确认实际生效代码。新增电平/时序组先看占用，避免改变公共MAX/TYP组而影响后项。

PAT引用区分资源名、起止标签和编译器生成符号。现有工程既有`JUDGE_PAT(name,__name)`，也有带标签调用；动态引用的`S:`/`SX:`随实际工程核对，不跨项目直接替换。向量含义需结合HEADER和当前TS、RZ/NRZ、marker、RPT解释。

## 供电、施压与交接

从原`POWER_ON/OFF`查DPS/MLDPS、PPMU、PDCL及继电器的真实连接。`FORCE_V_MLDPS`、`FORCE_V_PPMU`、`PIN_MODE`、`SET_LEVELN/LEVELS`等只在已核对的资源和范围上使用。

扫压需要持续运行时，采用与该针卡连接匹配的调压函数，避免公共上电宏中的复位、继电器重切或全引脚强驱破坏测试。比较阈值和参考电源是否随VDD变化，按本产品连接和允许条件决定；CP1 PVD示例的VREFP=min(VDD,3.3V)与先后顺序不是所有产品的默认供电方案。

发送脚转DUT结果输出前确认强驱关闭。CP1 PVD示例显式用`IO_OFF`完成交接，不能仅凭PAT末尾X推断释放。另一工程使用何种输出使能控制，须读其已有实现。

## 测频与数据

- 历史PLL示例用`SET_TFTM_MODE`、`JUDGE_FREQ`；先配置源及MCO，确认外灌条件、实际分频及测量脚，再根据SPEC计算ATE目标和限值。参考中PA8、/128和各频点属于该产品。
- Chroma ADC示例使用`SET_CAPTURE_MEM_MODE`、`READ_CAPTURE_MEM_BLOCK`，再按Site及槽位还原。明确起止索引是否包含末位、K单位、位序、字宽、有效位、NC槽与实际CH，不能照搬旧16K步长或某个CH数组。
- `SOCKET_SET`、`SOCKET_INC(FRZ_OFF)`、`JUDGE_RESULT_MS`、`PLAN_RESULT_MS`的分组和累计语义来自当前工程。多个比较/日志会覆盖临时结果，需要先锁存对应Site数据。
- 对搜索中的预期比较FAIL，先确认是否冻结Site/影响累计结果，再隔离该搜索比较并依据最终有效性判定；保留通信、仪器和先前测试的真实失败。CP1 PVD仅在每次搜索比较前后局部保存/恢复计划结果，不是任意函数的通用补PASS模板。

## 接入与证据

单项交付说明函数放置位置、`TEST_PRO`调用、全局依赖和需加载的PAT/DEC/TS。避免重复定义公共宏、资源名或电平组。

若包含生成器输出，检查实际生成PLN而不只看表格或模板。DEC/PAT通过、完整PLN通过与ATE实测分别报告。例如ADC ALL50只完成DEC/6个PAT编译；CP1 PVD扫压尚未原生编译；RCC V01_04的用户通过反馈也不等于整套CP3已验证。
