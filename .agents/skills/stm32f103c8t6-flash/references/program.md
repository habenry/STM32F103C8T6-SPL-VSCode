# 定位目标和下载

只按当前任务选择步骤。先读 [镜像核查](../../stm32f103c8t6-build/references/image.md)，确认来源、构建时间、加载范围和已占用数据页。若只是准备命令，提供带变量的示例到此为止。下载、复位、运行有外设动作的应用都要在用户要求的范围内。

## 确定工具、探针与实物

```powershell
cube --resolve programmer
cube programmer --help
```

若没有 `cube`，改用已安装的 `STM32_Programmer_CLI.exe` 及该版本帮助。下面以本机 Programmer 2.24.0 参数为例。关闭或协调占用探针的调试会话；不擅自终止用户任务。

1. 确认目标供电、GND、SWDIO、SWCLK 和需要时 NRST。检查 BOOT0 和负载状态。用户允许枚举时 `cube programmer -l stlink-only` 只列探针，核对序列号。不要拿 USB 串口号当 ST-Link 序列号。多板时先消除歧义。
2. 将 `$sn` 设为刚确认的探针号，拒绝空值。常规连接也可能暂停或改变板上状态。用户允许后执行 `cube programmer -c port=SWD "sn=$sn"`，看目标电压、Device ID、Flash size、连接速率。`0x410` 是中容量器件族线索，非 C8T6 完整证明；再核对芯片丝印、工程和 64 KiB 容量。容量寄存器 `0x1FFFF7E0` 是半字，单位 KiB。信息异常就停。
3. 重复核对 `$sn`、文件与范围。Keil 课程 AXF 可先通过 `fromelf` 导出有地址的 HEX 再预检，不要改扩展名冒充 BIN。检查启动后是否自动擦写（`11-1/11-2` 外部 Flash、`15-1` 参数页）或让电机动作。

## 只执行已选择的格式

`$image` 为本次已检查的绝对路径。仅限单个已确认的目标和用户明确要求的下载。`-w` 会写入并可能擦除涉及页，`-v` 要紧随下载参数。下例不加自动复位选项，不保证目标保持静止。

```powershell
if (-not $sn -or -not (Test-Path -LiteralPath $image -PathType Leaf)) { throw '缺少探针或镜像' }
switch ([IO.Path]::GetExtension($image).ToLowerInvariant()) {
    '.hex' { cube programmer -c port=SWD "sn=$sn" -w "$image" -v }
    '.elf' { cube programmer -c port=SWD "sn=$sn" -w "$image" -v }
    '.bin' {
        if (-not $loadAddress) { throw 'BIN 需要已核实的实际加载地址' }
        cube programmer -c port=SWD "sn=$sn" -w "$image" "$loadAddress" -v
    }
    default { throw '未确认的文件类型' }
}
if ($LASTEXITCODE -ne 0) { throw '下载或校验失败，保留完整日志' }
```

`$loadAddress` 用链接表确认过的十六进制字符串。HEX/ELF 不手动补基址。工具退出成功外，还需日志明确写入且校验成功。若需启动，在确认负载安全、BOOT0 正确后再按任务 `cube programmer -c port=SWD "sn=$sn" -rst` 或手动复位；有 bootloader 时验证其跳转。记录烧录地址、字节数、校验和上电行为。切勿用一次点灯推断其他外设正确。

已有 Keil 下载配置时也可使用对应 Target 的 Flash Download，先查调试器、SW 端口、Flash Algorithm、擦除策略、Verify、Reset and Run。算法名 `STM32F10x_128.FLM` 不代表实际容量；不要自动全擦或再用第二个工具重复写。
