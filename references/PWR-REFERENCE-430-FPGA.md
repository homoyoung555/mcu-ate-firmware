# 430 FPGA PWR唤醒示例复核

日期：2026-10-19
原因：用户指出POWER中应有唤醒测试。此前仅基于420集合POWER.c/RTC.c推进新方案，范围不完整；本次扩展到产品提供的430 FPGA示例，修正“缺少唤醒”的泛化判断。

## 已定位的参考与当前调用状态

| 参考路径（相对D:/Codex/KEIL/PCD102/PCD102_FPGA_TEST） | 已有代码 | 当前源码状态 |
| --- | --- | --- |
| shencikang/PWR/STOP/Src/main.c | GPIO/EXTI唤醒、WFI/WFE/ISR方式及STOP入口 | 定义DBG_STOP_ENABLE；main配置唤醒脚并调用PWR_Enter_STOP。存在DBG_STOP调试配置，不直接作为量产功耗条件 |
| shencikang/PWR/PWR_Combine/Src/main.c | GPIO/EXTI、RTC闹钟、IWDG、I2C相关配置以及STOP入口 | main:409调用RTC_Init，410的IWDG_Init被注释，425的PWR_Enter_STOP被注释；当前循环翻转标志脚，不能声称此快照实际进入STOP完成RTC/IWDG唤醒 |
| luohong/08_WDG/01_IWDG/01_IWDG_WakeUp/Src/main.c | 启用LSI/IWDG，配置Stop/Standby进入分支 | 当前#define Test_Stop，启用看门狗后进入STOP；Test_Stanby未定义。未见完整的ATE来源/结果判定，不将复位观察示例当成量产PASS闭环 |
| shencikang/PWR/DBGMCU | GPIO唤醒及多个低功耗调试分支 | 采用编译宏选择路径；调试配置属于示例条件，不默认复制进测流窗口 |

PWR目录另有PWR_I2C_Wakeup_STOP、PWR_LPTIM、PWR_LPUART等工程。已定位不等于逐条完成审阅或默认全部纳入本产品生产测试。

## RTC通路的具体证据

PWR_Combine main.c:334的RTC_Init启动LSE并选其为RTC源，配置闹钟、EXTI17和RTC/RTC_Alarm中断；RTC_Alarm_IRQHandler在309附近清闹钟及EXTI标志并处理计数。已有这一配置链，后续应优先复用、核对与STOP入口的连接，不另写无依据的初始化方案。

本快照PRLL实际为327、闹钟计数10，注释仍写32768/32768=1Hz。不能据注释宣称闹钟为10秒，实际分频/时间按寄存器定义核算。UART printf、MCO、标志脚快速翻转等用于示例观察，不等同于ATE量产结果接口或纯低功耗电流条件。

## 与旧420及430正式工程的边界

重新检查HEX V01_09、V01_10、V01_12、V01_13、V01_14及420验证版的POWER.c：这些版本的POWER_TEST确实主要是接收参数后WFI并停留，未见该函数自身的RTC/IO/IWDG完整唤醒配置/结果判定。这个局部结论仍有效，但不能推广到提供的全部430 PWR材料。

430正式ATE工程分发尚未接入PWR执行体；旧未批准ate_cases_power草稿也不能当作已有生产覆盖。原RTC-WAKE-001中“需要补”的含义收缩为集合适配、启用路径及ATE闭环检查，不能因420某函数没有而默认新增一套测试或修改原协议。

若ATE本身通过刺激和电流/电平恢复观察唤醒，也应纳入实际覆盖证据；仅查C源码未见PASS不能断言系统完全没有唤醒测试。当前未取得对应ATE流程/日志，不替其作无覆盖或已全覆盖的结论。

## 来源身份与下一步

- PWR_Combine/Src/main.c SHA256：`49a6cb7ea4bd1a21f725bfb92752e90cfc599233fdb736155dfd9352bcd68bfd`。
- STOP/Src/main.c SHA256：`67c8defe50c0c18b777c002b5f1c65b2ff318dac1901b61fba74bc528aa620a5`。
- IWDG_WakeUp/Src/main.c SHA256：`e9bae78ee4b9661c36d7ce3479509821272f8b8ef0778f25412a77cf16959d2c`。

后续按现有PWR示例整理源×模式×编译开关×实际调用×ATE判定矩阵，再适配集合编号/参数及平台。现有示例的调用事实、文件中的PASS注释、FPGA验证及430量产硬件验证分别登记。本次未修改、构建或烧录任何示例。
