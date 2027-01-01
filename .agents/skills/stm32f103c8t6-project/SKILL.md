---
name: stm32f103c8t6-project
description: 新建、接手、迁移或重新生成 STM32F103C8T6 / F103C8 工程。用于江协例程导入、Keil MDK 标准库模板、传统 CubeMX 的 .ioc、STM32CubeF1 HAL/LL、VS Code + CMake/GCC 工程及保留用户代码。
license: MIT
---

# STM32F103C8T6 工程

先查实际目标、工程根和未保存改动。目录中有多个课程、小程序或多个构建目标时按用户指定的那一个工作。仅要求识别时说明入口及证据即可。

| 任务或证据 | 动作 |
| --- | --- |
| `Project.uvprojx` + `Start/stm32f10x.h`、`Library`、江协课号 | [导入课程和 Keil 工程](references/keil.md)，在新目录保留分组、编码和目标 |
| `.ioc`、`Core/`、`Drivers/STM32F1xx_HAL_Driver` 或明确要求 CubeMX | [创建、重载和安全再生成](references/cubemx.md)，先核对 `STM32F103C8Tx` |
| 已有手写、Make、CMake，或从 MDK 移到 VS Code | [工程辨别与迁移](references/porting.md)，先明确是换编辑器、编译器还是驱动库 |

未指定时，已有工程沿用其工具链；跟随课程用 SPL；明确要 CubeMX 用传统 CubeMX + CubeF1。纯新项目没有偏好时优先用本地可构建的路线并说明选择。不要因工作区名带 CubeMX2 就生成 `.ioc2`。空工程不擅自带上 LED、串口或 RTOS。

核对[芯片、板卡和容量](../stm32f103c8t6-env/references/board.md)，再按需[配置](../stm32f103c8t6-configure/SKILL.md)、[实现](../stm32f103c8t6-firmware/SKILL.md)和[实际构建](../stm32f103c8t6-build/SKILL.md)。交付说明改了哪份工程、怎样复现、哪些还未验证。
