# 从江协例程建项

## 选课与导入

先看[课号索引](../../stm32f103c8t6-env/references/materials.md)。`2-1` 已经点亮板载灯，不是空工程；要空模板就只保留必要框架。`3-1` 带阻塞延时，默认 PA0 外接 LED。只要模块时不要导入整份工程、整个中断文件或重复 `main`。

整课导入示例：在工作区根执行，换成用户要的课号和新目录。脚本查到的 `Directory` 是只读来源。仅适用于当前课程目录结构，先确认 `.uvprojx` 引用没有指向其他路径和外部构建动作。

```powershell
$ex = & '.\.agents\skills\stm32f103c8t6-env\scripts\Find-F103.ps1' -Lesson 9-2
[xml]$xml = Get-Content -LiteralPath $ex.Project -Raw -Encoding UTF8
$t = $xml.Project.Targets.Target
$t.TargetOption.TargetCommonOption | Format-List Device,PackID,Cpu,OutputName,OutputDirectory
$t.Groups.Group.Files.File.FilePath
Select-String -LiteralPath $ex.Project -Pattern 'RunUserProg\d>1|UserProg\dName>[^<]'
```

```powershell
$dst = New-Item -ItemType Directory -Path '.\F103App' -ErrorAction Stop
foreach ($item in 'Project.uvprojx','Start','Library','User','System','Hardware') {
    $src = Join-Path $ex.Directory $item
    if (Test-Path -LiteralPath $src) {
        Copy-Item -LiteralPath $src -Destination $dst.FullName -Recurse -ErrorAction Stop
    }
}
```

若目录存在，停下比较，不加 `-Force`。这是新建源码副本的白名单，不适用于覆盖已有工程。要保留个人调试配置时另查 `.uvoptx`、`DebugConfig` 及绝对路径；不带个人窗口、清理批处理、历史 Objects/Listings。文件编码按原件保留。

## 课程的工程约定

- 这些目标是 `Target 1` / `STM32F103C8` / ARMCC 5。`Start` 放多款启动文件，但工程只汇编 `startup_stm32f10x_md.s`。`system_stm32f10x.c` 的 `SystemInit` 由启动代码调用，核查 `SYSCLK_FREQ_72MHz` 和实际 HSE；不要把 XML 中 `CLOCK(12000000)` 直接当作晶振或 HCLK。
- `TargetOption.TargetArmAds.Cads.VariousControls` 中 `Define` 是 `USE_STDPERIPH_DRIVER`；本机 `Keil.STM32F1xx_DFP.pdsc` 对 `Dname="STM32F103C8"` 补 `STM32F10X_MD`。独立编译须显式提供这两个宏，不改通用头文件解锁一串密度宏。
- `User` 放 `main.c`、`stm32f10x_conf.h`、`stm32f10x_it.c`。`Library` 内 `misc.c` 提供 NVIC 等。`System` 放 Delay、Timer 等系统模块，`Hardware` 放设备驱动，并非每课都有。新增 `.c` 同步加入正确 Group，新增头路径写到目标 IncludePath；检查 `IncludeInBuild`。同名 IRQ 可能已在驱动里实现。
- 首次在副本上[构建基线](../../stm32f103c8t6-build/references/keil.md)，再改功能。若基线失败，区分原项目依赖缺失与本次修改。仅用 VS Code 编辑时仍可调用 UV4，无须先改成 HAL。
