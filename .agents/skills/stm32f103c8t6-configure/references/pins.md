# LQFP48 引脚和复用

按[板级约束](../../stm32f103c8t6-env/references/board.md)、本地 DS 表 5 和 RM0008 Rev 17 §9.3、§9.4 核对。F1 每脚用 `CRL/CRH` 的 MODE/CNF，复用组合由 AFIO 管；没有逐脚的 AFR 或 `GPIO_InitStruct.Alternate`。芯片可选引脚不代表排针接着负载。

| 功能（按信号顺序） | 默认 | 本封装可用的常见改法与冲突 |
| --- | --- | --- |
| USART1 TX/RX | PA9/PA10 | 整对到 PB6/PB7，与 I2C1 默认、TIM4 冲突 |
| USART2、USART3 TX/RX | PA2/PA3、PB10/PB11 | 其他常见映射用到未引出的端口；USART3 与 I2C2 互斥 |
| I2C1、I2C2 SCL/SDA | PB6/PB7、PB10/PB11 | I2C1 可到 PB8/PB9（课程 OLED 是软件时序，不等于已重映射） |
| SPI1 NSS/SCK/MISO/MOSI | PA4/PA5/PA6/PA7 | 整组到 PA15/PB3/PB4/PB5 要处理 JTAG；软件片选可独立改脚 |
| SPI2 NSS/SCK/MISO/MOSI | PB12/PB13/PB14/PB15 | 注意蜂鸣器、传感器和 7 针 OLED |
| TIM1 CH1..4 | PA8/PA9/PA10/PA11 | CH2/3 与串口重合；主输出需 MOE。部分重映射影响互补和刹车脚 |
| TIM2 CH1..4 | PA0/PA1/PA2/PA3 | 部分 1：CH1/2 到 PA15/PB3；部分 2：CH3/4 到 PB10/PB11；完全：两组同时改 |
| TIM3 CH1..4 | PA6/PA7/PB0/PB1 | 部分：CH1/2 到 PB4/PB5。完全映射 PC6..9 未引出 |
| TIM4 CH1..4 | PB6/PB7/PB8/PB9 | 完全映射 PD12..15 不可用 |
| ADC1/2 IN0..9 | PA0..7、PB0..1 | 模拟输入，避免上下拉；内部通道另查 ADC1 |
| USB DM/DP、CAN RX/TX | PA11/PA12 | CAN 可到 PB8/PB9；移脚不能消除 USB/CAN 共享存储器限制 |

## 执行检查

- 先开 GPIO 端口 APB2 时钟，涉及 EXTI 选源或重映射再开 AFIO。推挽输出先预置关断电平再切模式，避免片选、低有效 LED、使能脚毛刺。输入上拉/下拉由对应 ODR 位确定；改整端口 ODR 会影响其他引脚。
- 重映射按组设置并复核所有同组信号。`PA13/PA14` 留作 SWD；确需 `PA15/PB3/PB4` 时只关 JTAG，保留 SWD：SPL `GPIO_PinRemapConfig(GPIO_Remap_SWJ_JTAGDisable, ENABLE)`；HAL `__HAL_AFIO_REMAP_SWJ_NOJTAG()`。`MAPR.SWJ_CFG` 读值不可靠，避免多处盲目读改写覆盖调试位。
- EXTI 同号只能选一个端口。例 `5-1` PB14：上拉及触发沿按传感器确定，`GPIO_EXTILineConfig(GPIO_PortSourceGPIOB, GPIO_PinSource14)` → EXTI14 → `EXTI15_10_IRQn`。HAL 选 GPIO_EXTI14 并查 `HAL_GPIO_EXTI_IRQHandler(GPIO_PIN_14)` 转发；不要再手写一套竞争清标志逻辑。
- EXTI0..4 各有向量，5..9、10..15 分组。共享处理函数逐条检查挂起与使能，只对已处理的 PR 位写 1 清除，别用 `|=` 清掉其他源。ISR 只记事件，消抖及等待松手放在前台。`3-4` 的 PB1/PB11 与 `5-2` 的 PB1、`10-2` 的 PB11 冲突，移植前先查是否实际调用了 `Key_Init`。
