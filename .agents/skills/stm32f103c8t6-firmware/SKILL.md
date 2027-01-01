---
name: stm32f103c8t6-firmware
description: 编写和移植 STM32F103C8T6 / F103C8 裸机与 FreeRTOS 固件。用于江协科技 SPL 标准库、STM32CubeF1 HAL/LL、串口协议、中断与 DMA、OLED、MPU6050、W25Q64、舵机、电机和板级驱动开发。
license: MIT
---

# STM32F103C8T6 固件

先检查当前编译目标的头文件、宏、启动向量和初始化调用。明确谁负责时钟、引脚、SysTick、IRQ、缓冲区和错误处理。保留现有风格；同一外设不要用两套库各初始化一次。

1. 取[课程索引](../stm32f103c8t6-env/references/materials.md)中的相近课号，先读 `User/main.c`、被调用的驱动和相应接线图。只移植需要的功能，先核对[资源冲突](../stm32f103c8t6-configure/SKILL.md)。
2. [SPL、HAL 与 LL](references/drivers.md)：PC13 点灯、定时器启动、回调、ADC DMA 和时间基准。API 签名以当前 F1 头文件为准。
3. [串口与异步收发](references/serial.md)：轮询、接收中断、DMA 空闲帧、课程数据包边界与丢帧验证。
4. [模块移植](references/modules.md)：按模块核对接线、总线时序、地址表示和最小读回。内部 Flash 有额外的链接和掉电约束。
5. [FreeRTOS](references/rtos.md)：仅项目需要时读，先判别原生 API 或 CMSIS 适配层及移植端口。

把应用改动放在可维护区，添加源文件后确认已进目标。用[构建技能](../stm32f103c8t6-build/SKILL.md)验证，并列出未上板时如何验证正确路径与断线、超时、溢出等错误路径。
