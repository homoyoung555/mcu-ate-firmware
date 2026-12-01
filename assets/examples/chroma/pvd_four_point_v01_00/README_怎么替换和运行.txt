PCD102 CP3 PVD四点法 ATE代码 V01_00 / 2026-11-24

直接使用
1. 目标是Chroma CP3，配合已下载的PCD102_CP3_FT_V01_14_DAC_RM.hex。
   本包不重新下载/修改HEX，不改生成器或原Excel，不覆盖你当前运行的ATE工程。
2. 打开Pvd_Test_直接替换.txt，把现有Pvd_Test()整体替换为文件里的两个函数：
   PVD_POWER_STEP(double vccVolt)以及Pvd_Test()；它们放在原Pvd_Test位置即可。
   保留原工程已有POWER_ON、POWER_OFF、VCC_MAX、SHMOO_LVL、IO_ALLPINS、TEST_NUM和电源脚声明。
   参考工程已经有VCC6、VCC_QSPI、VREFP、VCCA，因此调压按这四路跟随。
3. 默认触发PA0，FT[1FFF1904]必须为48000000；TS1实际绑定200ns。
   若现场FT触发为PD10(48000C0A)，用“触发改PD10_可选”中的两份PAT替换同名触发PAT。
   两套只改HEADER引脚，不改变位序/位宽/标签；只能选一套，不能同名重复加载。
4. 当前工程若已有Trigger_HL_5mS、Trigger_Send、PE3_PE5_Compare且内容一致，无需重复加载PAT。
   否则使用pat目录这三份PAT及配套pin.dec；它们来自今天CP3 V0.8引脚分离包。
   默认包头为PA0；结果比较是PE3、PE5，禁止继续比较FBIST的PD9/PD8。
5. 今天回导PLN的TEST_PRO里Pvd_Test目前是注释行。首次单项调试时，启用该行；
   确认不要同时运行旧Download_Code覆盖本次V01_14固件。这里提供函数片段，不假称完整可下载工程。
   PVD观察期间结果脚H/L是输入比较，不能继续强制电压或发送SWD时钟。

每档实际流程
  POWER_ON(VCC_MAX=5.5V) -> 触发H5ms/L5ms -> 发送01 -> 等500us ->
  发送0E -> 等200us -> 发送档位01..07 -> 等1ms ->
  P1比较LL -> P2比较HH -> P3比较HH -> P4比较LL -> POWER_OFF。
每档一次独立上电；四点之间保持供电和固件运行，不插NRST、不重新握手。
HH=PVDO1，VCC低于阈值；LL=PVDO0，VCC高于阈值。它们不是CPU最终PASS/FAIL。
本代码是四点窗口资格检查，不是连续扫描精确测出下降/上升阈值。

沿用的生成器参考与电压
  参考母本：MCU_Workbench_WORKSPACE/input/workbook/program_PCD102_V0.8.xlsx。
  PVD!A4:H17，七个case；FLOW第229行Pvd_Test；内缩量30mV照原表保留。
  公式：P1=down.max-guard(LL)，P2=down.min+guard(HH)，
        P3=up.min+guard(HH)，P4=up.max-guard(LL)。

档位  首次发送     P1/LL   P2/HH   P3/HH   P4/LL (V)
01    01 0E 01     2.87    2.73    2.83    2.97
02    01 0E 02     3.02    2.88    2.98    3.12
03    01 0E 03     3.27    3.13    3.23    3.37
04    01 0E 04     3.72    3.58    3.68    3.82
05    01 0E 05     3.97    3.83    3.93    4.07
06    01 0E 06     4.22    4.08    4.18    4.32
07    01 0E 07     4.47    4.33    4.43    4.57

默认保留母本当前全部七档。若本次只需SPEC备注中的1档和7档，取消代码中这行的注释：
  if(item!=0 && item!=6) continue;
其他表格和参数不用改。原SPEC正文还写最小/中间/最大三档，本次不替设计裁定该差异。
上述电压是现有母本参考值，不是本次重新确认430所有档位名义阈值；设计改表后需同步更新数组。

本次改动
  原回导发送DE、0F、case；当前集合入口必须改为01、0E、case。
  比较由PD9/PD8改为PE3/PE5；保留动态S:标签调用和每档四点顺序。
  补齐500us/200us字节间隔和末档位后1ms配置等待，不加100ms。
  专用PVD_POWER_STEP保留原四路电源及随VCC变化的输入比较电平，
  去掉原POWER_Shmoo_ON里的RST_LVL、逐点重新切继电器/全局PIN_MODE；避免在四点之间改成零电平或改变复位状态。
  每点保留四路FORCE的2ms、LEVELS的3ms、末尾10ms建立预算，未标成最短保证。
  不修改原POWER_Shmoo_ON，其他ADC/频率/功耗流程不受影响。

生成器与本次直接代码的边界
  本包是直接替换ATE函数；生成器源码、母本和原生成程序均保持原样。
  当前PVD renderer只有进入码/四点比较，不会自动补本固件所需500us/200us/1ms等待。
  日后重新生成会覆盖直接改动；仅把FLOW.step改HL-1-14-X、meas pin改PE3+PE5，
  仍不足以保留本次微秒等待和专用连续调压函数。需要生成器接入时应另行对其渲染逻辑适配。

已验证
  七档28点顺序/电压公式、动态档位发送和标签、PAT 1010前导/MSB位序/帧尾、
  PA0触发/200ns时序、PE3/PE5比较、实际V01_14 AXF接收01/0E/档位并持续输出LL/HH/HH/LL均通过。
  模型中的PVDO是人工状态，不证明芯片模拟阈值或真实电源建立时间。
  原Excel、生成器源码、基线PLN和固件HEX哈希保持。

尚未验证
  本机当前未找到deccmp/patcmp/plncmp可执行文件，未完成CRAFT DEC/PAT/PLN编译。
  尚无本ATE片段的机台实测。请先在当前Chroma工程编译，再单颗跑一档核对电源和电平。
  不能把这里的数字/ARM模型PASS当成机台编译通过或PVD模拟PASS。
