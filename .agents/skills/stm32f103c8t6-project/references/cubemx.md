# 传统 STM32CubeMX 生成路线

适用于 `.ioc`，不是 `.ioc2`。本机 `D:\STM32CubeMX\help\UM1718.pdf` Rev 50 第 3.3.2 节、表 1（p48-51）给出命令边界。先查[安装和固件包](../../stm32f103c8t6-env/references/tools.md)。

## 新建与回读

用 MCU Selector 选 `STM32F103C8Tx`、LQFP48，不用 `CB`。System Core → SYS → Debug 选择 Serial Wire 保留 SWD。确认实物有晶体且需要外部时钟才在 RCC 选 Crystal/Ceramic Resonator；设置 Clock Configuration 并处理冲突。按用户需求设引脚、DMA、NVIC。Project Manager 选需要的 CMake/GCC 或 MDK-ARM 版本，记下固件包和生成路径。

命令行可先创建不带业务外设的 `.ioc`。把示例中的目录替换为已创建的**独立空目录**，在该目录外准备文本脚本，路径含空格时按本版帮助加双引号。以下 `load`、`saveas`、`load` 回读流程在 6.19.0 验证过：

```text
load STM32F103C8Tx
project name F103App
project toolchain CMake
project compiler GCC
config saveas D:\work\F103App\F103App.ioc
config load D:\work\F103App\F103App.ioc
exit
```

```powershell
$script = (Resolve-Path -LiteralPath '.\create-mx.txt').Path
Push-Location -LiteralPath 'D:\STM32CubeMX'
try {
    & .\jre\bin\java.exe --add-opens=java.desktop/java.awt=ALL-UNNAMED --add-exports=java.desktop/sun.awt=ALL-UNNAMED -jar STM32CubeMX.exe -q $script
    if ($LASTEXITCODE -ne 0) { throw 'CubeMX 进程失败' }
} finally { Pop-Location }
```

逐项查 `OK`，有 `KO`、异常或目标不符就停。首次用 `config saveas`，本机首次 `config save` 曾返回 `KO` 但进程退出码为零。读取实际 `.ioc` 的 `Mcu.CPN` 或 `Mcu.UserName=STM32F103C8Tx`、`Mcu.Package=LQFP48`、`ProjectManager.TargetToolchain`、`CompilerLinker` 和 `FirmwarePackage`。共享字段 `Mcu.Name=STM32F103C(8-B)Tx` 无法单独证明容量。初始配置不等于 72 MHz 或已启用 SWD，按要求配置并重载确认。

## 修改和再生成

1. 先记录用户改动和当前可构建基线。对已有 `.ioc` 用 `config load` 或 GUI 打开隔离副本，核对工程路径、相对引用、自定义模板、生成前后动作，避免写回原项目。只查参数时不保存、升级或生成。
2. 修改必要资源；在 Pinout、Clock Configuration、外设配置、DMA 和 NVIC 页面核对依赖。无界面操作时只用本版本确认过的命令；文本差异要能由 CubeMX 重载，不能只改 `*_Value` 缓存字段证明时钟生效。
3. 确认本地有匹配的 `STM32Cube_FW_F1_V*`、路径可写、目标正确，再在独立暂存工程中 Generate Code；命令行使用 `config load <暂存ioc>`、`project path <暂存目录>`、`project generate`、`exit` 各占一行。`generate code <path>` 只生成一部分，不能代替完整项目。缺包或需登录时说明缺项，不把账号密码写进脚本。
4. 比较 `.ioc`、`main.c`、时钟、MSP、IRQ、DMA、`stm32f1xx_hal_conf.h`、启动、链接和构建文件。保留成对的 `USER CODE BEGIN/END` 原标记和自有模块；检查生成区外已有修改再逐项合并，避免两个 IRQ、重复句柄或未入目标的 `.c`。
5. 核实生成目标仍为 C8，固件包、加载地址、RAM 和保留区不变。按[构建](../../stm32f103c8t6-build/SKILL.md)重编。明确区分保存配置、完整生成、编译成功和板端行为。
