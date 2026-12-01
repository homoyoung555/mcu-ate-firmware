# Flash高速擦写读：用户提供的E407独立工程参考

审阅日期：2026-10-19。用户说明现有Flash高速擦写读使用单独pattern，并提供其他产品工程供审阅。本次仅检查工程/源码/历史输出；没有修改、重编译、烧录或执行Flash操作。用户随后确认了采用参考固定表、单轮擦写/顺序比较并接入集合的方法，见FLASH-HF-001 v1.0.0；并非照搬E407的寄存器、触发脚或时序数值。

## 精确工程身份

路径：`D:/PRA/PT104/KEIL/temp/flash/Flash_V01_02_release/MDK-ARM/Project.uvprojx`。工程Device/Define为PY32E407xE，ARMCC V5.06 update4；实际编入`../Src/main.c`及`../Src/system_py32e407.c`。这是其他产品参考，不是PT104或430可直接使用的寄存器/页大小配置。

| 文件 | SHA256 |
| --- | --- |
| Src/main.c | bca22ddb059e1946edeba865d6ca6c44de0a8578f3b27bf839cb3bcedd7e331b |
| MDK-ARM/Project.uvprojx | edc9eb9329f8e31564d6938d7c831e51b95efc14e7554c50369cd7b3fe744062 |
| readme.txt | a40644c570bff84cfcd818e328438881fe5bf79504d8e3aa1e3e43e342af9cf3 |
| Drivers/PY32E407_HAL_Driver/Inc/py32e407_ll_flash.h | a10c6256c45de607081a5c0acaf3dd1fcaa2a3d2a6670562808ca4a9f57f8055 |

## 实际流程及覆盖

1. 独立下载/执行，没有集合发送选择和参数接收。README要求下载后断电再上电，PA13高→低→高→低、间隔2ms，等待300ms后读取PA13/PA14，HH通过、LH失败。源码main.c:77..93只依次等待高→低→高，未等待最后一低即切时钟/执行；不能据README声明源码完整校验了四相触发或2ms脉宽。
2. 时钟配置在触发之后（main.c:96、245..295）。选择HSI/2为PLL源，LL_RCC_PLL_SetMulFactor(22)，Flash latency6。附带LL函数把传入倍率减2编码；按HSI16MHz和默认前后分频1推算名义176MHz。SystemCoreClock/SysTick却填写160MHz，README还混有V01_03/04与160/176MHz及PLLX21说明，频率标记不一致；实际频率仍需查器件配置/实测，不能用软件变量证明。APP_MCO调用被注释。
3. APP_FLASH（main.c:109..215）目标起点0x0807F000，DATA为128个uint32_t，即512字节；长度sizeof(DATA)×8=4096字节，范围0x0807F000..0x0807FFFF。
4. 解锁→等待两Bank BUSY清零→清EOP→启用sector erase→对起始地址写触发→等BUSY结束/EOP→清EOP并关闭擦除→逐32位检查4096字节全1。
5. 每次LL_FLASH_PageProgram都从同一个DATA首地址取数据，外层每次前进FLASH_PAGE_SIZE。附带E407xE头文件定义page512字节、sector4096字节；LL编程函数写128个32位字，在index达到127后使能编程启动，再写最后一个字（ll_flash.h:1031..1054）。因此一sector8页重复相同512字节数据表，不能直接把此写序或页大小用于430。
6. 编程结束锁Flash，然后从低到高逐字读回整个4096字节，以DATA索引0..127循环比较。任一擦后全1/编程数据不符进入FAIL死循环；全部完成才PASS。DATA表包含AA/55及其他固定混合数值，没有额外的全0、正反CKBD轮次或随机地址置换；“random read”测试名称本身不足以证明必须随机地址，需求含义继续核对。
7. 数据表声明为const，程序为Flash执行。目录历史map列APP_FLASH在0x080001F5、DATA在0x080007D8；仅为既有产物证据。迁移需用新构建布局确认程序/常量留在指定非待测Bank、实际读写覆盖完整目标区。

## 适配前的实质差异

- E407参考只跑一个固定频率条件。PCD102主表要求Normal160MHz、Boost192MHz两次，而旧pattern为144MHz，不能直接用E407的176MHz替代。是否两个独立构建或同固件选条件尚未确定，不自动加入集合或增加触发参数。
- E407为4KB/sector、512B/page；PCD102地址表为8KB/sector、256B/page。保持“目标末sector完整覆盖”的方法时须重算地址、循环次数和数据表重复周期，不能继续照抄sizeof(DATA)×8而漏掉半区。430编程单位、缓冲加载与触发步骤按本芯片核对。
- BUSY、EOP、HSI/PLL ready等等待无软件期限，亦未显式汇总Flash错误标志。按公共有限操作等待/首错规则适配，不能靠自动重试遮蔽错误；ATE总体超时仍需保留。
- 原FAIL将PA13/PA14改为推挽LH，无法直接满足失败保留SWD读取4字节诊断的约定。PASS/FAIL、触发脚及ATE交接需按目标芯片接口处理；不能只加诊断变量而保留失败接管读口。
- 高频读取的真实阵列访问、缓存/预取条件、volatile访问和链接布局需验证，不为了扩大测试自动增加新的图形/循环或更改等待周期。

## 证据及下一步

目录历史build_log记录2026-09-01在其他路径构建0 errors/1 warning（APP_MCO未使用），并有HEX/AXF/map。此记录不等于本次重建、当前源码与HEX完全一致或430硬件验证；300ms是参考ATE等待，尚非新产品已确认完成时间。

审阅当时曾建议独立固件；用户随后提出除SRAM外倾向集合，并在核对具体流程后明确回复“确认”。当前按FLASH-HF-001 v1.0.0执行集合组织及“一次擦除→全1校验→参考固定表逐页写满→顺序全区比较→结果”，不新增多图形/伪随机地址读取；产品电压/频率、页/sector、触发/结果及诊断地址/编码继续适配，不能把方法确认扩展为430实现或硬件通过。
