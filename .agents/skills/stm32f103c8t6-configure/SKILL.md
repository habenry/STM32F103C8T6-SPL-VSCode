---
name: stm32f103c8t6-configure
description: 配置 STM32F103C8T6 / F103C8 引脚、AFIO 重映射、时钟、GPIO/EXTI、PWM、TIM、ADC、串口、I2C、SPI、USB/CAN、DMA/NVIC 与低功耗。用于 CubeMX .ioc、标准库或寄存器配置、接线规划和资源冲突检查。
license: MIT
---

# STM32F103C8T6 外设配置

先看[核心板约束](../stm32f103c8t6-env/references/board.md)和工程已有初始化。按实际布线列出 `功能 → 引脚/有效电平 → 外设/通道 → AFIO → 时钟 → DMA/IRQ → 占用方`。只查询时给出可行组合和冲突，不改工程。

| 需求 | 只读对应章节 |
| --- | --- |
| GPIO、引脚复用、SWD、EXTI | [LQFP48 与 AFIO](references/pins.md) |
| HSE/PLL、定时、捕获、编码器、PWM | [时钟与定时器](references/clocks-timers.md) |
| ADC 扫描、DMA 请求、NVIC | [采样和中断](references/adc-dma-irq.md) |
| 串口、I2C、SPI、USB、CAN | [总线与信号](references/buses.md) |
| RTC、停机唤醒、看门狗、RTOS 时基 | [低功耗与时基](references/power.md) |

SPL 从 `User/main.c` 沿调用定位 `System/`、`Hardware/`，不要假定目录里所有模块都已启用。CubeMX 配置按[再生成流程](../stm32f103c8t6-project/references/cubemx.md)查 `.ioc`、MSP、IRQ 和生成结果。未生成的手写工程不强加生成器。

交付时给出资源冲突的处理、参数计算、需接的线、[启动调用](../stm32f103c8t6-firmware/SKILL.md)和可测现象。不要把配置成功当成波形或通信已经验证。
