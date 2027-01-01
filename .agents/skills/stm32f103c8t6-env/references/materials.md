# 工作区资料导航

在含 `.agents` 的工作区根执行 PowerShell。脚本相对于自身定位 `STM32资料.lnk`，只取目标路径，不运行快捷方式。快捷方式失效或迁到其他机器时用 `-Root '解压后的资料根目录'`，不要把 `.lnk` 当成目录拼接。没有资料时改读实际工程和 ST 手册，标明未核对的板级假设。

```powershell
$find = '.\.agents\skills\stm32f103c8t6-env\scripts\Find-F103.ps1'
$r = & $find
$r | Format-List
& $find -List | Format-Table Id,Title
$ex = & $find -Lesson 10-2
$ex | Format-List
Get-Content -LiteralPath $ex.Main -Encoding UTF8
Get-ChildItem -LiteralPath (Join-Path $ex.Directory 'Hardware') -Filter '*.c'
```

`$ex.Project` 指向 `Project.uvprojx`，`$ex.Diagram` 是配套 JPG。缺失的可选路径为空。默认 `程序源码/程序源码/STM32Project-有注释版`，加 `-Plain` 取无注释版；两版按 `程序说明.txt` 功能相同。课件定位 `$r.Slides`，引脚速览看 `$r.Manuals` 中 `STM32F103C8T6引脚定义.png` 或同名 xlsx。模块接线看图再核对实际代码；注释掉的 remap、目录里未调用的驱动不占脚。不要直接在资料库构建，或运行随附批处理、安装器。

## 课号到源文件

从 `User/main.c` 追调用，下表文件相对该课的 `Hardware/`，以 `S:` 标记 `System/`。`1-1` 是接线图目录，`1-3` 和 `1-4` 是独立模块，不是工程。`1-4` 提供 4 针 I2C 和 7 针 SPI 两套 OLED 实现。

| 课号 | 功能与定位 |
| --- | --- |
| 2-1、3-1、3-2、3-3 | 模板 PC13、PA0 闪烁、流水灯、PB12 蜂鸣器，见 main；3-1 引入 S:Delay.c |
| 3-4、3-5、4-1 | `Key.c`、`LED.c`，光敏 `LightSensor.c`、`Buzzer.c`，`OLED.c` 和 `OLED_Font.h` |
| 5-1、5-2 | `CountSensor.c` PB14 EXTI；`Encoder.c` PB0/PB1 双线外部中断计数 |
| 6-1、6-2 | S:Timer.c，TIM2 内部计时、PA0 外部时钟 |
| 6-3、6-4、6-5 | `PWM.c` TIM2 CH1 呼吸灯、CH2 舵机 `Servo.c`、CH3 电机 `Motor.c` |
| 6-6、6-7、6-8 | `IC.c` TIM3 测频、PWMI 测占空比；`Encoder.c` TIM3 编码器测速 |
| 7-1、7-2、8-1、8-2 | `AD.c` 单路和轮询多路；S:MyDMA.c 存储器搬运；`AD.c` ADC1 四通道循环 DMA |
| 9-1 至 9-4 | `Serial.c`：USART1 发送、收发、HEX 包、文本包 |
| 10-1、10-2 | `MPU6050.c`、`MPU6050_Reg.h`；10-1 使用 `MyI2C.c`，10-2 用硬件 I2C2 |
| 11-1、11-2 | `W25Q64.c`、`MySPI.c`，先软件 SPI 再 SPI1，外部存储器 |
| 12-1、12-2、13-1 | 备份寄存器、S:MyRTC.c、修改主频并检查时间基准 |
| 13-2 至 13-4 | 睡眠串口唤醒、停止 EXTI 计次、待机 RTC 唤醒 |
| 14-1、14-2、15-1、15-2 | IWDG、WWDG、S:MyFLASH.c 和 Store.c 内部存储、容量和 UID 读取 |

## 手册定位

下列是这份本地 PDF 从 1 起算的页码。先按芯片数据手册筛选外设，再查跨系列 RM0008。版本变化时按表名和章节检索，不硬套页码。

| `$r.Manuals` 中的文件 | 入口 |
| --- | --- |
| `STM32F103x8B数据手册（英文）.pdf`，DocID13587 Rev 17 | p10 外设表，p12 时钟，p26 LQFP48，p28-33 引脚及脚注，p34 存储器，p35 起电气，p108 订货号 |
| `STM32F10xxx参考手册（英文）.pdf`，RM0008 Rev 17 | p59 引导/等待周期，p89 RCC，p158 GPIO，p175-180 AFIO，p196 IRQ/EXTI，p203 表 63，p214 ADC，p281 表 78 DMA1 |
| 同上 | p291 TIM1，p364 通用 TIM，p481 RTC，p493/499 看门狗，p622 USB，p654 CAN，p699 SPI，p752 I2C，p786 USART，p1074 电子签名，p1077 DBG |
| `STM32F10xxx参考手册（中文）.pdf`，基于 Rev 9 | p54 RCC，p105 GPIO，p130 中断，p142 DMA，p155 ADC，p199/253 TIM，p457 SPI，p493 I2C，p516 USART。与英文版章节顺序不同 |
| `STM32F10xxx Cortex-M3编程手册.pdf` PM0056、`STM32F10xxx闪存编程参考手册（英文）.pdf` PM0075 | 前者 p105 起 NVIC、SCB、SysTick；后者 p11 起读写/擦除，p23 起寄存器。中文闪存手册为另一文档 PM0042 |

`$r.SPL` 下 `Libraries/STM32F10x_StdPeriph_Driver/{inc,src}`、`Libraries/CMSIS/CM3` 和 `Project/STM32F10x_StdPeriph_Examples` 用于核实 SPL V3.5.0。`STM32F103xx固件函数库用户手册.pdf` 来自旧版 UM0427；签名、标志清除行为以工程实际头文件及实现为准。`$r.Modules` 下 `1-...` 看原理图、`2-...` 看 ST-Link、`3-` 到 `14-` 看外设资料。网络收集例程可能面向其他型号。

七项技能的组织参考 [keysking/STM32C5DevSkills](https://github.com/keysking/STM32C5DevSkills/tree/8edc30ad3f3fae8c27abd8b82a8994421d4c3209/skills)（MIT）。课程源码来自本地江协科技资料，板卡与手册以各自版本为准；技能包不重新分发课程、SDK 或工具。
