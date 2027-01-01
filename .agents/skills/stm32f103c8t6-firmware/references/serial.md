# 串口收发与协议

先对照[总线参数](../../stm32f103c8t6-configure/references/buses.md)。保留现有协议。`9-1` 到 `9-4` 的 `Hardware/Serial.c` 是四份替代实现，不要全部加入同一目标。

## 选择数据通路

- 偶发发送：轮询检查 TXE，给有限超时；DMA/IT 发送时，直到完成回调前缓冲区不可失效或复用。栈上的格式化数组不能直接异步发完就返回。使用有界格式化，处理输出截断。控制台与二进制协议不要抢同一 UART。
- SPL 中断：开 USART、RXNEIE 和 NVIC，`USART1_IRQHandler` 只抓取状态与字节并入队。F1 的 RXNE 读 DR 即清，处理 ORE/FE/NE/IDLE 需按 RM0008 §27 的读 SR 后读 DR 序列，避免额外读走下一字节。`9-2` 单字节槽 + 标志不能容纳突发数据。
- HAL 中断：`HAL_UART_Receive_IT(&huart1, &rx_byte, 1)` 在初始化后挂第一次，`rx_byte` 必须持久。IRQ 调 `HAL_UART_IRQHandler`；`HAL_UART_RxCpltCallback` 核对实例、入队、重挂并检查返回。`HAL_UART_ErrorCallback` 记录 `ErrorCode`，按本版 HAL 的状态和错误类型决定是否恢复接收，不能在 IRQ 里死循环等 `HAL_BUSY`。
- DMA：USART1_RX 对应 `DMA1_Channel5`，TX 对应 Ch4。查本版 `stm32f1xx_hal_uart.h` 是否有 `HAL_UARTEx_ReceiveToIdle_DMA`，有则确认 UART IDLE IRQ 和 DMA IRQ 都已转发。循环模式将 `HAL_UARTEx_RxEventCallback` 的 `Size` 当作本轮可读终点，不是每次的增量，`Size == N` 合法。记录上次位置，处理 HT/TC/IDLE 重合与跨尾两段；处理落后整圈会丢数据，需计数或流控。普通 DMA 完成后按库语义重挂，循环 DMA 不在每次 IDLE 重启。没有该 API 时沿用现有定长/中断方式或按 F1 时序设计 IDLE 与 CNDTR 快照。

## 按课程协议测试

| 来源 | 线格式 | 易错点 |
| --- | --- | --- |
| `9-3` | `FF` + 4 个原始字节 + `FE` | 不是 ASCII 十六进制字符串。负载内可出现 FF/FE，按长度推进，尾错或超时重同步。|
| `9-4` | `@MSG\r\n` | 原 `Serial_RxPacket[100]` 写入前没有容量判断。文本有效载荷最多 99 字节，留出 `\0`；超长丢弃整帧并恢复。|

状态机在前台或任务中消费有界队列。测试分段到达、连发两帧、空包、错误尾、最大合法包、超长后紧跟合法包和断线后恢复；校验 `rx_bytes`、`frames_ok`、`overflow`、`errors`。协议允许帧中有间隔时不能把一次 IDLE 当一帧。没有硬件可把解析器与收字节解耦做主机测试。
