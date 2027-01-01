# FreeRTOS 在 F103C8 上的边界

课程目录是裸机示例；只有工程或任务明确用 RTOS 才引入。定位 `FreeRTOSConfig.h`、`portable`、内存分配器、启动文件和 `cmsis_os*.h`，沿用原生或 CMSIS-RTOS v1/v2。按编译器选择实际 Cortex-M3 port，例如 GCC 的 ARM_CM3，不用带浮点上下文的 M4F 端口。

1. 核对 SVC、PendSV、SysTick 的向量和配置别名，确保各有一个实际处理者。HAL tick 与 RTOS tick 分工见[时基](../../stm32f103c8t6-configure/references/power.md)。不要在 RTOS 工程运行课程中重设 SysTick 的延时实现。
2. 使用与端口匹配的优先级分组，常用 4 位都给抢占。区分未移位的 `configLIBRARY_MAX_SYSCALL_INTERRUPT_PRIORITY` 与已移位的 `configMAX_SYSCALL_INTERRUPT_PRIORITY`。只有优先级数值大于等于库阈值且端口允许的 ISR 才能调用对应 `...FromISR`；按 `xHigherPriorityTaskWoken` 触发移植层规定的切换。高紧迫度 ISR 只记录，交给合适上下文处理。
3. 明确队列拷贝的是值还是指针。DMA 完成只通知已稳定的数据段，避免把会立刻覆盖的地址交给慢任务。I2C/SPI 多任务共享时用单所有者或互斥，IRQ 中不用 mutex。周期任务按实际 tick 用 `pdMS_TO_TICKS` 和绝对周期唤醒，核对短周期是否被取整为零。
4. 20 KiB 需要同时容纳静态区、主栈、任务栈、堆、队列和缓冲。原生 `xTaskCreate` 栈深通常按 `StackType_t` 个数，CMSIS-RTOS2 `stack_size` 是字节。动态分配按工程选一个 `heap_*.c`；静态 `ucHeap` 若已在 `.bss` 不能重复计入。查创建返回、栈水位、最小剩余堆、断言和溢出钩子；最坏负载下验证，不能靠空闲状态的 map 推断峰值。
