---
name: stm32f103c8t6-flash
description: 为 STM32F103C8T6 / F103C8 校验烧录文件及地址，使用 ST-Link SWD、STM32CubeProgrammer 或已有 Keil 下载配置烧写、验证、复位；处理连接失败、BOOT 跳线和下载错误。应用内部参数存储用固件技能。
license: MIT
---

# STM32F103C8T6 烧录

先分清只查文件、检查接线、下载和启动。用户只要求命令或预检时停在离线阶段。下载前确认目标和固件；启动会使电机等负载动作时先确认安全状态。

1. 读[板卡与跳线](../stm32f103c8t6-env/references/board.md)和[固件边界](../stm32f103c8t6-build/references/image.md)。确认真实加载地址、引导区、预留页；不能从 BIN 文件名猜地址。
2. 依[选探针与下载](references/program.md)识别探针序列号、目标容量、具体文件。多板或信息不一致就停下确认。选择一种下载方式，不连刷多次。
3. 失败读[连接和恢复](references/recovery.md)。保持原有保护与数据；整片擦除、修改选项字节、清除保护不是普通下载的一部分。
4. 分开记录写入、回读校验、复位和功能现象。校验通过但程序不工作时转[调试](../stm32f103c8t6-debug/SKILL.md)，不要盲目重复烧录。
