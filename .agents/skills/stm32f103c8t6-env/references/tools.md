# 在此 Windows 工作区定位工具

优先使用项目锁定的版本。下面是编写时本机存在的候选路径，不是可移植保证。用 `Get-Command`、`Test-Path -LiteralPath` 和实际版本输出更新结论；不要全盘扫描或把本机路径写入共享工程。

```powershell
Get-Command cube,cmake,ninja,arm-none-eabi-gcc,arm-none-eabi-gdb,STM32_Programmer_CLI,UV4 -ErrorAction SilentlyContinue
Get-Item -LiteralPath 'D:\keil5\UV4\UV4.exe','D:\keil5\ARM\ARMCC\bin\armcc.exe','D:\STM32CubeMX\STM32CubeMX.exe' -ErrorAction SilentlyContinue
Get-ChildItem 'D:\keil5\ARM\PACK\Keil\STM32F1xx_DFP',"$env:LOCALAPPDATA\Arm\Packs\Keil\STM32F1xx_DFP" -Directory -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath "$HOME\STM32Cube\Repository" -Directory -Filter 'STM32Cube_FW_F1*' -ErrorAction SilentlyContinue
```

## 三套不能互相代替的依赖

- **MDK**：课程是 `Keil.STM32F1xx_DFP.2.2.0`、ARMCC 5.06 update 5 build 528、`uAC6=0`。本机候选 `D:\keil5\ARM\ARMCC\bin`，AC6 另在 `ARM\ARMCLANG\bin`。DFP 供应器件定义等，不是 SPL 本身。缺失时用正式授权的工具和相符 Device Pack；不要直接切换编译器消除报错。
- **传统 CubeMX**：本机 `D:\STM32CubeMX`，器件数据库 `db\mcu\families.xml` 中查 `RefName="STM32F103C8Tx"`，引脚库 `db\mcu\STM32F103C(8-B)Tx.xml`。检查工程 `ProjectManager.FirmwarePackage` 与实际 Cube 仓库（可能自定义）或随工程带的 `Drivers`。`.ioc` 可保存不表示固件包已安装。F1 HAL 需要 `Drivers/STM32F1xx_HAL_Driver` 和相符 CMSIS，不能拿 SPL ZIP 代替。
- **VS Code / CLI**：`cube` 候选 `$HOME\.local\stm32cube\bin\cube.exe`，另查 `~/.vscode/extensions/stmicroelectronics.stm32cube-ide-core-*/resources/binaries`。编辑器、CMake 工具、调试器、交叉编译器是不同组件。

```powershell
cube --version
cube --list
cube --resolve mx
cube --resolve programmer
cube cmake --version
cube ninja --version
cube arm-none-eabi-gdb --version
```

按任务选命令。`cube --list` 有 GDB 不等于有 GCC；查 `arm-none-eabi-gcc -dumpmachine` 应为 `arm-none-eabi`，不要用主机 MinGW。若通过 `cube` 提供编译器，确认真实 `bin` 在构建进程 PATH 中，连同 objcopy、size、ld、Ninja 一并核对。只改当前进程；先找现有安装，不擅自安装 SDK、接受条款或升级全局工具。

## CubeMX2 兼容性

本机 `cube mx` 指向 CubeMX2 1.2.0；当时 `cube mx finder device info --cpn STM32F103C8T6` 返回 `Device not found`，`cube mx finder device list --series STM32F1` 为 `data: []`。这是当前安装的查询结果，不推断所有版本。要求 MX2 时先核对版本和实际设备响应，再看有无 F1 软件包、生成支持。后端异常与查无型号是两种情况。

若需重测，查询前后 `cube mx list-running-instances`。只关闭本次新建、确认无人共用的实例（`cube mx shutdown --port <实际端口>`）。不要关掉已有 GUI 或会话。若不支持，说明原因并用[传统 CubeMX](../../stm32f103c8t6-project/references/cubemx.md)或已有工程；用户严格限定 MX2 时先说明阻塞，不换芯片，不拿 C5 的 HAL2 命令改 `.ioc`。`cube programmer`、`cube stlink-gdbserver` 可独立核查。
