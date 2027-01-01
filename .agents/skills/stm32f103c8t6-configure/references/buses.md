# 总线与信号

先查[引脚组](pins.md)与[DMA 表](adc-dma-irq.md)。接口电平、时序和吞吐以当前外设和模块两端较低上限为准。

## USART

- USART1 在 APB2，USART2/3 在 APB1，都是外设时钟而非 TIM 倍频时钟。异步 TX 复用推挽，RX 输入，按线路上拉；CH340 交叉 TX/RX、共地、确认 3.3 V 逻辑。板载 Micro USB 不会自动把 PA9/PA10 转成串口。
- `9-2` USART1 PA9/PA10 是 9600，核对双方波特率、字长、停止位、校验、流控；带校验时留意有效数据位数。F1 过采样 16，BRR 的编码整数约为 `round(PCLK/baud)`，72 MHz/9600 → 7500 即 `0x1D4C`。用连续 `0x55` 测单比特约 104.17 µs。
- 选轮询、RXNE 中断或 DMA 之一作为 RX 所有者；不要 ISR 和 DMA 同读 DR。`TXE` 表示数据寄存器可写，`TC` 才表示最后一帧发完。详见[串口实现](../../stm32f103c8t6-firmware/references/serial.md)。

## I2C

- 硬件主机 SCL/SDA 复用开漏，软件模拟为普通开漏；两根线有到合适逻辑电源的外部上拉。核对模块已带上拉、电压和并联阻值。先查空闲双高再看 START、地址、ACK、寄存器、重复 START、数据、NACK、STOP。
- I2C1/2 时钟来自 PCLK1。先以标准模式验证，可沿用 `10-2` 的 50 kHz；100 kHz、PCLK1=36 MHz 下标准模式 CCR=180、TRISE=37。快速模式另按占空比、上升时间和 RM0008 §26 推算。不要写其他系列的 `TIMINGR`。
- 工程内部保留七位地址；F1 HAL 主机地址参数、SPL `I2C_Send7bitAddress` 需要左移一次。SPL 库根据方向处理 bit0，先检查驱动传入的是 `0x68` 还是已移的 `0xD0`。单字节、双字节和多字节接收的 ACK/POS、清 ADDR、BTF、STOP 顺序不同；用本版库或按 RM 时序处理，异常返回恢复接收状态。

## SPI

- SPI1 取 PCLK2、SPI2 取 PCLK1；主机 SCK/MOSI 复用推挽，MISO 输入，软件 CS 用普通输出并预置高，主机软件 NSS 检查 SSM/SSI。对齐 CPOL/CPHA、MSB、位宽和分频。`11-2` SPI1 模式 0、MSB、/128，PCLK2=72 MHz 时 SCK=562.5 kHz。加速要同时满足 F103 电气表和从片限制。
- 每发一帧也接收一帧，处理 RXNE 防 OVR；读时发哑字节产生时钟。命令、地址、哑周期和数据按器件要求保持 CS；最后等发送完成和 BSY 清零再释放。先只读 ID，见[模块移植](../../stm32f103c8t6-firmware/references/modules.md)。

## USB 与 CAN

本片 USB FS **设备**与 bxCAN 共用专用 SRAM，不能同时工作，即使 CAN 改到 PB8/PB9 也不行。复核 `USB_HP_CAN1_TX_IRQHandler`、`USB_LP_CAN1_RX0_IRQHandler` 所有权。USB 检查 D-/D+、上拉和精确 48 MHz。CAN 需要收发器和总线两端适当终端，`bitrate = PCLK1 / (Prescaler × (1+BS1+BS2))`，先用内部回环验证控制器，再按实际网络确认采样点、过滤器、ACK 和错误计数。
