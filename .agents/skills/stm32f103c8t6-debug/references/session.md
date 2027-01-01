# 用对当前镜像的符号

## 不接硬件

以实际 ELF/AXF 及其 map 为准。`$elf` 是带调试符号的本次文件。HEX 和 BIN 不含源码行信息。

```powershell
cube arm-none-eabi-gdb -nx -q -batch $elf -ex 'info address Reset_Handler' -ex 'info address main' -ex 'x/2wx 0x08000000'
arm-none-eabi-addr2line -e $elf -f -C $pc
```

第一条是无偏移应用示例，第二条仅在装有对应 binutils 时使用。可加 `info address USART1_IRQHandler` 查是否落在默认弱处理函数。Keil AXF 在 GNU GDB 可能提示 `RW_IRAM1 outside of ELF segments`，不要仅据此推断 RAM 溢出或用它下载；用同版本 `fromelf --text -v`、Keil map、HEX 和实际加载区交叉核对。离线 `x` 读到文件内容，不是板上寄存器或 RAM 现状。

## 实板会话

1. 先明确是否允许暂停、复位、继续运行和下载。调试暂停时电机、看门狗等可能仍运行。需要保留故障现场时不要用会复位、自动下载或 run-to-main 的配置。
2. Keil 选实际目标，核对 Debug → ST-Link、SW、速率、启动脚本、Load Application at Startup、Run to main 和 Flash Download 选项。用 Registers、Call Stack、Disassembly、Memory 取证。VS Code 先读 `.vscode/launch.json` 和 tasks；区分 `launch` 与 `attach`，检查 `preLaunchTask`、reset、load、runToEntryPoint 以及调试器隐式操作。
3. 仅在需要时使用独立服务，先 `cube stlink-gdbserver --help`、`cube --resolve programmer` 和[探针选择](../../stm32f103c8t6-flash/references/program.md)。`$cp` 取实际 Programmer CLI 所在的 bin 目录，`$port` 是所选空闲端口，`$sn` 唯一确定。示例按本机 7.14 的 `-g` attach、`-d` SWD，附加仍可能暂停目标。不要同时让 IDE 和另一份服务抢探针。

```powershell
cube stlink-gdbserver -d -g -i $sn -p $port -cp "$cp"
```

服务就绪后在另一终端运行：

```powershell
cube arm-none-eabi-gdb -nx -q $elf -ex "target remote 127.0.0.1:$port"
```

```gdb
info registers
bt
x/8i $pc
info breakpoints
```

先保存状态再设断点。只有允许继续运行才 `continue`。`load` 会改写固件，不属于只读检查。退出前确认需要保留暂停还是恢复运行，`detach` 可能让目标继续。只停止本次启动的服务。遇到复位循环、栈损坏或 Fault 进入[异常定位](faults.md)。
