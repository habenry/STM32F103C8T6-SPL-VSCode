# VS Code、CMake 与 Arm GCC

## 选构建入口

先读 `CMakePresets.json`、`CMakeUserPresets.json`、工具链、`CMakeLists.txt`、`.vscode/tasks.json`。`cube` 能运行 GDB 或 Ninja 不代表 Arm GCC 已装。检查实际执行环境；编译器、配套 binutils 和构建程序必须能在同一个进程环境被找到。

```powershell
Get-Command cmake,ninja,arm-none-eabi-gcc,arm-none-eabi-objcopy,arm-none-eabi-size -ErrorAction SilentlyContinue
arm-none-eabi-gcc -dumpmachine
cmake --list-presets=all
```

有 preset 时分别选配置和构建名称，不假定都叫 Debug。设 `$cfg`、`$build` 为实际名称。只存在 configure preset 时从配置结果取 `$out`。

```powershell
cmake --preset $cfg
cmake --build --preset $build --parallel
```

无 preset 时，在确认目标使用 GCC 且已找到 `$toolchain` 后，选择全新 `$out`，例如 `build/f103-debug`：

```powershell
cmake -S . -B $out -G Ninja "-DCMAKE_TOOLCHAIN_FILE=$toolchain" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
cmake --build $out --parallel --verbose
```

逐条检查退出码。使用 `cube cmake` 则配置和构建都用同一入口，核实 `CMAKE_MAKE_PROGRAM` 和 `CMAKE_C_COMPILER` 指向正确位置。已有 Makefile 先读 `PREFIX`、`GCC_PATH`、`BUILD_DIR` 和默认目标；只运行构建目标。不要把链接下载命令的默认目标直接当作构建。VS Code 让语言服务使用对应 `compile_commands.json`；修改 IntelliSense 不能解决真实编译错误。

## 目标与产物

- `arm-none-eabi`，C/ASM 和链接目标一致：`-mcpu=cortex-m3 -mthumb -mfloat-abi=soft`，无 `-mfpu`。换工具链时使用新构建目录防止旧缓存。检查 `-T` 参数及 map 路径，`KEEP` 向量表，确认启动文件确实被链接。
- HAL 常用 `USE_HAL_DRIVER`、`STM32F103xB`，相应 CMSIS、`stm32f1xx_hal_conf.h`、所需 HAL/Ex 模块。SPL 用[另一组宏和启动文件](../../stm32f103c8t6-project/references/porting.md)。`undefined reference` 先复核源清单、库顺序和条件宏；看到 `AREA` 或 `DCD` 汇编错误先查是否误用了 ARMASM。`Reset_Handler`、`SystemInit`、IRQ、SysTick 必须匹配。
- `Hard/soft float` 冲突排查预编译库。`_write`、`_sbrk` 等未实现要明确 libc、堆与重定向需求；不盲目引入 semihosting。浮点 `printf`、大字体或 RTOS 堆超限先查 map，按需裁剪。

```powershell
arm-none-eabi-size -A $elf
arm-none-eabi-objdump -h $elf
arm-none-eabi-nm -n $elf | Select-String 'Reset_Handler|SystemInit|main|IRQHandler'
arm-none-eabi-objcopy -O ihex $elf app.hex
arm-none-eabi-objcopy -O binary $elf app.bin
```

`$elf` 应为本次实际路径，导出前用段表确认 LMA 空洞和输出名，不覆盖不明产物。按[镜像核查](image.md)复核。
