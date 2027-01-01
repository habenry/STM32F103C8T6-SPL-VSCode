---
name: stm32f103c8t6-build
description: 编译和链接 STM32F103C8T6 / F103C8 固件，排查 Keil uVision、ARMCC、ArmClang、GCC、CMake/Ninja 和 Make 错误，检查 AXF/ELF、map、HEX/BIN、向量表与 Flash/SRAM 占用。
license: MIT
---

# STM32F103C8T6 构建

定位实际工程根、目标、构建配置与产物目录。资料库中例程先[导入副本](../stm32f103c8t6-project/references/keil.md)。先检查构建钩子是否会连接探针、烧录或调用外部脚本；仅编译时排除这些副作用。

1. `*.uvprojx` 用 [Keil 批构建](references/keil.md)；`CMakePresets.json`、`CMakeLists.txt` 或 `Makefile` 用 [GCC 与 VS Code](references/gcc.md)。有其他工程时沿用其构建入口。缺程序先[定位工具](../stm32f103c8t6-env/references/tools.md)。
2. 读第一条实质错误，核对真实编译命令、宏、头文件、启动与链接。修改后保持同一目标重建。退出码、日志和产物都要对应本次构建。
3. 用[产物核查](references/image.md)核对加载地址、RAM、堆栈、启动区和参数区。需要 HEX/BIN 离线预检时用[检查脚本](scripts/check_image.py)。

报告构建命令、目标、错误/警告、产物位置和容量余量。只构建不操作硬件。明确要求下载时转[烧录](../stm32f103c8t6-flash/SKILL.md)。
