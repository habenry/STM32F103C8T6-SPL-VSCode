# ADC、DMA、IRQ

## 采样链

1. 先分清 `7-1` 单路、`7-2` 软件逐个选通道与 `8-2` 扫描 DMA。ADC1/2 设 APB2 时钟，GPIO 设模拟输入；ADCCLK ≤14 MHz。外部信号确认源阻抗、电压范围、参考电源和共地。12 位右对齐满量程 4095，电压换算用实测 VDDA。
2. 规则组设置通道、序号 rank、采样周期、对齐和触发。`8-2` 用 PA0..3 → IN0..3 → rank 1..4，扫描 + 连续，ADCCLK=12 MHz、55.5 周期采样。一次转换需 `55.5+12.5=68` 周期，四路一轮约 22.67 µs，不是四路同时采样。高阻源加长采样并实测建立误差。
3. 需要固定帧率时选择 F1 `EXTSEL` 支持的触发，例如 TIM3_TRGO，配置 TRGO 源并关闭自由连续转换；整个序列时间须短于触发间隔，先就绪 DMA/ADC 再开触发。触发源和引脚重映射以 RM0008 §11 为准。
4. F1 ADC 上电稳定、校准后才开始数据采集。普通独立扫描 DMA 使用 ADC1。`ADC1->DR` 固定地址，外设和存储器半字宽，内存递增，方向 P→M，循环模式，长度以传输单元计，不是字节。四路长度 4 的半传输只有两路；需半满/全满各一整帧时长度至少 8 且为 8 的整数倍。详见[启动示例](../../stm32f103c8t6-firmware/references/drivers.md)。

## DMA1 固定映射

本地英文 RM0008 Rev 17 p280 图 50、p281 表 78，按 C8 外设筛选。表 78 的 TIM1/Ch3 一格为横线；图 50 和本机 CubeMX `db/mcu/IP/DMA-STM32F103G_dma_v1_0_Modes.xml` 的 `DMA1_Channel3` 都列有 `TIM1_CH2`，下表据此列出。**每行同时只允许一个请求源**；不存在 DMAMUX、stream 或任意改通道。TX/RX 从 MCU 角度看。

| 通道 | ADC / 总线请求 | TIM 请求 |
| --- | --- | --- |
| 1 | ADC1 | TIM2_CH3、TIM4_CH1 |
| 2 | SPI1_RX、USART3_TX | TIM1_CH1、TIM2_UP、TIM3_CH3 |
| 3 | SPI1_TX、USART3_RX | TIM1_CH2、TIM3_CH4/UP |
| 4 | SPI2_RX、USART1_TX、I2C2_TX | TIM1_CH4/TRIG/COM、TIM4_CH2 |
| 5 | SPI2_TX、USART1_RX、I2C2_RX | TIM1_UP、TIM2_CH1、TIM4_CH3 |
| 6 | USART2_RX、I2C1_TX | TIM1_CH3、TIM3_CH1/TRIG |
| 7 | USART2_TX、I2C1_RX | TIM2_CH2/CH4、TIM4_UP |

例：USART1_RX 与 I2C2_RX 都用 Ch5。重映射 GPIO 不会换 DMA；保留高吞吐口 DMA，另一端改 IT、轮询或换外设。只用 PWM 而未开 TIM DMA 请求时不占 DMA 通道。`8-1` 的内存搬运也会占用所选通道。

## 中断和数据链闭环

- 先开 DMA1 时钟，再写通道寄存器。停通道、清本通道旧标志后才改地址、长度、宽度。HAL 确认 MSP 的 `__HAL_LINKDMA`、DMA 初始化顺序、通道 IRQ 到 `HAL_DMA_IRQHandler`，再看外设 IRQ 和对应回调。普通模式完成后按需重装，循环模式不在每个回调重复启动。
- 检查 `外设事件/请求使能 → 状态位 → NVIC ISER / 优先级 → 启动向量拼写 → 唯一实现 → 清标志 → 消费者`。F103 实现 4 个优先级位，数值小优先级高。SPL `NVIC_PriorityGroup_2` 等不要由多个驱动反复覆盖；RTOS 另查[优先级边界](../../stm32f103c8t6-firmware/references/rtos.md)。
- 看 `CNDTR` 的变化与 TC/HT/TE 标志区分未触发、完成、传输错误或未服务。验证每路用不同已知输入，调换两路验证 rank，比较两次以上完整帧，避免只看首样本。
