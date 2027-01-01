# Keil MDK 批构建

## PowerShell 示例

工作目录为已检查过的工程副本。先用 XML 核对真实 `TargetName`、`Device`、`pCCUsed`、`uAC6`、输出目录和前后构建动作。多目标按用户实际目标选择；下面针对本地课程的 `Target 1`。使用相对文件名并指定工作目录可避免上级带空格、中文和 `+` 被错误拆分。

```powershell
$uv = 'D:\keil5\UV4\UV4.exe'
$dir = (Resolve-Path -LiteralPath '.').Path
$proc = Start-Process -FilePath $uv -WorkingDirectory $dir -WindowStyle Hidden -ArgumentList '-b "Project.uvprojx" -t "Target 1" -o "build.log"' -PassThru -Wait
$proc.ExitCode
Get-Content -LiteralPath '.\build.log' -Tail 30
Get-Item -LiteralPath '.\Objects\Project.axf','.\Listings\Project.map'
```

`-b` 为增量，需干净验证宏、工具链切换或未知旧产物时改 `-r` 重建。`-f` 会下载，不能用于纯编译。检查日志中编译器、目标、错误/警告汇总和输出；退出 0 正常、1 要看警告、≥2 先处理失败。没有新日志不能用旧 AXF 报成功。增量无变化时明确记录未重链接。工程若只输出 AXF，可用同工具链的 `fromelf` 按需导出（先查是否多个加载区）：

```powershell
$fromelf = 'D:\keil5\ARM\ARMCC\bin\fromelf.exe'
& $fromelf --text -v .\Objects\Project.axf
& $fromelf --i32combined --output=Project.hex .\Objects\Project.axf
& $fromelf --bin --output=Project.bin .\Objects\Project.axf
```

只选需要的命令，逐条检查 `$LASTEXITCODE`。有多个加载区优先保留带地址的格式；不要把多个二进制直接拼起来。核查 [map、HEX 和 BIN](image.md)。

## 常见故障

| 首个错误 | 检查 |
| --- | --- |
| 目标不可用、编译器版本缺失 | 课程用 ARMCC V5.06 update 5，`uAC6=0`；查 MDK 安装、正式授权和 DFP，不擅自改为 AC6 |
| `Please select first the target` | `STM32F10X_MD` 在 DFP 或编译参数是否生效，且未定义另一密度/Value Line |
| `cannot open source input file` | 当前 Target 的 `Start;Library;User;System;Hardware` 实际路径、`USE_STDPERIPH_DRIVER`、`stm32f10x_conf.h` 及 `misc.h`，不要引用其他课的同名头 |
| `L6218E` 未定义 | 查定义所在 `.c` 是否进当前 Group（如 `misc.c`、`Serial.c`），符号大小写、条件编译或 C++ 链接 |
| `L6200E` 重复 | 查多个启动、`main`、系统文件、IRQ，尤其 `Hardware/Serial.c` 与 `User/stm32f10x_it.c` |
| `L6406E` 或区域放不下 | 查 map 大对象、堆栈、字体与实际保留页。超许可大小与物理超容量分开处理，不能把 `C8` 改为 `CB` |
