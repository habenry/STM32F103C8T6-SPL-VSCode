---
name: stm32f103c8t6-debug
description: 排查 STM32F103C8T6 / F103C8 上电不跑、HardFault、时钟错误、串口乱码、OLED 黑屏、PWM/ADC/DMA/中断和 FreeRTOS 卡死，使用 Keil、VS Code、ST-Link GDB、map 或寄存器定位故障。
license: MIT
---

# STM32F103C8T6 调试

从复现步骤、上次正常版本、实际板卡接线和本次 AXF/ELF 入手。确认用户是否允许连板、暂停、复位。先保留现场，不把下载或清空 Flash 当成默认调试步骤。

| 现象 | 路径 |
| --- | --- |
| 下载器无法连接 | [SWD 连接恢复](../stm32f103c8t6-flash/references/recovery.md) |
| 查符号、堆栈、断点、VS Code 或 Keil 会话 | [调试器](references/session.md) |
| 复位循环、卡在启动或异常处理 | [启动与 Cortex-M3 Fault](references/faults.md) |
| 外设无信号、丢帧、任务卡死 | [按现象取证](references/peripherals.md) |

无硬件可先查[产物和向量](../stm32f103c8t6-build/references/image.md)、时钟推导、初始化与中断调用链。把事实和待验证的假设分开，每次只改变能区分原因的条件。修复后复现原场景并说明仍缺的观测，不把静态推断当成上板结果。
