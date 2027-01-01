---
name: stm32f103c8t6-env
description: 检查 STM32F103C8T6（F103C8、Blue Pill）开发环境，定位本工作区 STM32资料、江协课程和手册，辨别 Keil/SPL、CubeMX/STM32CubeF1、VS Code、Arm GCC、ST-Link 工具与缺失依赖。用于环境诊断、找资料及选型。
license: MIT
---

# STM32F103C8T6 环境与资料

从用户指定的板卡、工程和库出发。只查资料时不安装软件、不创建工程、不连接板子。

1. 本目录的 `STM32资料.lnk` 指向资料库，不是待编译工程。先看[本地索引](references/materials.md)，用[只读查询](scripts/Find-F103.ps1)按课号找原理图、代码和配套接线图。原件留在资料库，实验在工程副本中做。
2. 查[器件和核心板](references/board.md)区分芯片能力、这张板的接线、课程外接模块。`C8` 按 64 KiB Flash / 20 KiB SRAM，不能以相近型号扩容。
3. 按[工具定位](references/tools.md)只检查当前路线需要的程序与包。课程是 Keil + 标准外设库；传统 CubeMX 用 `.ioc` 和 F1 HAL/LL。装有 CubeMX2、`cube` 或编辑器扩展本身不能证明支持这颗芯片。
4. 报告实测路径、版本、能完成的动作、阻塞项和最小补齐步骤。安装或改全局配置需有需求；无需为可用的 Keil 工程补装 GCC。

按任务继续：[建项](../stm32f103c8t6-project/SKILL.md) · [外设配置](../stm32f103c8t6-configure/SKILL.md) · [写固件](../stm32f103c8t6-firmware/SKILL.md) · [构建](../stm32f103c8t6-build/SKILL.md) · [烧录](../stm32f103c8t6-flash/SKILL.md) · [调试](../stm32f103c8t6-debug/SKILL.md)。
