# STM32F103C8T6-SPL for VS Code

**跟着江协科技学 STM32 标准库，用 VS Code 完成建工程、写代码、编译、烧录和调试。**

适用于 **Windows x64 · STM32F103C8T6 · SPL V3.5.0 · ST-Link / SWD**。这是独立的学习项目，不是江协科技或 ST 的官方工程。配套视频：[江协科技 STM32 入门教程](https://www.bilibili.com/video/BV1th411z7sn/)。

老师说“打开 GPIOA 时钟”“配置 TIM2”“清除中断标志”时，照着学、照着写。老师点击 Keil 的 `Add Existing Files`、`Build`、`Download` 时，换成下文的 VS Code 操作。这里不需要 Keil、MDK Pack 或 CubeMX 生成代码，也不要求把 `GPIO_Init()` 换成 HAL 写法。

**首次安装**：[导入配置](#profile) → [准备工具链](#toolchain) → [生成工程](#new) → [编译](#build) → [连接与烧录](#flash)。

**日常使用**：[视频操作对照](#keil) · [右键与书签](#edit) · [断点调试](#debug) · [复制下一课](#next) · [排错](#faq)。

## 这套环境如何工作

```mermaid
flowchart LR
    A[VS Code 本课工作区] --> B[CMake + Ninja]
    B --> C[Arm GCC]
    C --> D[ELF 和 MAP]
    C --> E[BIN 和 HEX]
    E -->|写入 BIN 并校验| F[STM32CubeProgrammer]
    D -->|从 ELF 读调试符号| G[GDB + ST-Link GDB Server]
    F --> H[ST-Link / SWD]
    G --> H
    H --> I[STM32F103C8T6]
```

| 层次 | 负责什么 | 在哪里 |
| --- | --- | --- |
| 编辑器配置 | 扩展清单、界面布局，以及实际使用的版本记录 | [profiles](profiles/) |
| 本地插件 | 右键插入芯片头文件、查找项目头文件 | [源码](tools/spl-headers/) · [VSIX](tools/f103-spl-headers-1.0.0.vsix) |
| 工程模板 | 任务、补全、调试、宏、链接脚本、PC13 示例 | [template](template/) · [生成脚本](New-Lesson.ps1) |
| 编译、下载、调试工具 | 由 `cube` 和已安装的本机工具包提供 | 需要另装，见下文 |
| 固件库 | ST 的标准外设驱动、CMSIS、启动代码 | 由使用者提供原版 SPL，不在仓库中再分发 |
| 学习辅助 | 7 个可选的 STM32 开发技能、资料索引和离线检查脚本 | [.agents/skills](.agents/skills/) |

<a id="profile"></a>
## 1. 导入 VS Code 配置

下载并解压整个仓库，或用 Git 克隆。下文 PowerShell 命令都从**含有本 README 的仓库根目录**开始。先安装 [Visual Studio Code](https://code.visualstudio.com/)，重新打开终端，用 `code --version` 确认命令可用。

1. 在 VS Code 左下角点齿轮，进入 **配置文件 / Profiles**。也可按 `Ctrl+Shift+P` 搜索 `Profiles: Open Profiles`，中文界面搜“配置文件”。
2. 点 **新建配置文件 / New Profile** 右边的下拉箭头，选 **导入配置文件 / Import Profile...**，选择本地文件 [STM32F103C8T6-SPL.code-profile](profiles/STM32F103C8T6-SPL.code-profile)。
3. 核对名称 `STM32F103C8T6-SPL` 和扩展清单，点 **创建 / Create**，等待市场扩展安装。若本机已有同名配置，不要覆盖正在工作的环境；做试验时可改名，并同步修改命令中的 `--profile` 参数。
4. 在新配置中安装本地头文件插件。可以在扩展面板的 `...` 菜单选择 **从 VSIX 安装**，也可以在仓库根目录运行：

```powershell
code --profile "STM32F103C8T6-SPL" --install-extension ".\tools\f103-spl-headers-1.0.0.vsix"
code --profile "STM32F103C8T6-SPL" --list-extensions --show-versions
```

如果安装提示找不到配置文件，请先完成第 3 步。安装后列表应该有 `local-stm32.f103-spl-headers@1.0.0`。本地插件未上架，不会随市场扩展自动下载。需要时执行 `Developer: Reload Window` 重载窗口。安装扩展和信任工作区前请自行检查来源与源码。

<details>
<summary>展开：配置文件包含什么？为什么没有 STM32 官方扩展？</summary>

导出基准：VS Code 1.151.1，Windows x64。原配置没有单独的用户设置、用户任务、自定义快捷键和代码片段，因而导出文件没有为这些项目填充空壳。C 语言关联、包含目录和快捷编译入口保存在工程里。配置含界面状态和 7 个市场条目，其中中文语言包为应用级共享项。

| 扩展 | 快照版本 | 作用 |
| --- | --- | --- |
| `ms-vscode.cpptools` | 1.36.0，预发布版 | IntelliSense、跳转、`cppdbg` 调试 |
| `ms-vscode.cmake-tools` | 1.25.10 | 识别 CMake 工程和预设 |
| `ms-vscode.cpptools-extension-pack` | 1.5.1 | C/C++ 扩展包 |
| `ms-vscode.cpptools-themes` | 2.0.0 | C/C++ 主题 |
| `ms-vscode.cpp-devtools` | 0.9.3 | C/C++ 开发辅助 |
| `alefragnani.bookmarks` | 14.2.0 | 学习书签 |
| `ms-ceintl.vscode-language-pack-zh-hans` | 1.148.2026122615 | 共享的简体中文语言包，不强制切换显示语言 |
| `local-stm32.f103-spl-headers` | 1.0.0 | 独立 VSIX，右键引用头文件 |

前五个扩展保留版本固定信息。未固定的书签、语言包可能安装可用的新版本。[extensions.lock.json](profiles/extensions.lock.json) 是版本和 VSIX SHA-256 对照表，不是 VS Code 自动执行的安装器。原版本下架或不兼容时，请在扩展面板选可用版本，优先确认 Microsoft C/C++ 和 CMake Tools，然后重新验证。配置导入需要访问扩展市场，不是离线安装包。

一种实用的分工：**默认**留给 MinGW 普通 C 程序，**STM32F103C8T6-SPL** 用于本课程，**stm32** 用于 ST 官方开发工具、CubeMX、HAL/LL 或其他芯片。本仓库只导出中间一个。工具包安装好后，SPL 工程通过 `cube`、CMake 和 GDB 调用它们，不必在 SPL 配置中再装一套同类补全与调试插件。

VS Code 配置文件不是芯片选择器。本模板锁定 C8T6。更换芯片要重新核对设备宏、启动文件、中断表、时钟、Flash 和 RAM 布局及下载检查。不要只改配置文件名或去掉容量检查。

</details>

首次安装 Bookmarks 可能询问是否信任发布者 **Alessandro Fragnani**。自行确认后再决定。书签不是编译依赖；若取消导致市场扩展没装完，在这个配置中补装 `ms-vscode.cpptools` 和 `ms-vscode.cmake-tools` 即可继续。不要为了省去提示关闭全局安全设置。

<a id="toolchain"></a>
## 2. 准备 STM32 工具链

**已有 `cube` 的读者先检查，避免重复安装。** 全新 Windows 环境可以在独立的 `stm32` 配置中安装 ST 官方 [STM32CubeIDE for Visual Studio Code](https://marketplace.visualstudio.com/items?itemName=stmicroelectronics.stm32-vscode-extension)，按引导初始化 CLI 和 Bundle Manager。工具装在本机用户目录里，回到 SPL 配置也能使用。需要烧录时还要准备适用的 ST-Link USB 驱动。

```powershell
cube --version
cube bundle list
```

命令找不到时重新打开终端，或检查 `Test-Path "$HOME\.local\stm32cube\bin\cube.exe"`。若该文件存在，可以使用 `& "$HOME\.local\stm32cube\bin\cube.exe" bundle list`；如果不存在，请先完成工具初始化。脚本优先查这个位置，再查 `PATH`。只有电脑上的 MinGW `gcc.exe` 无法编译此工程。

| 用途 | Bundle 名称 | 本次验证的安装目录版本 |
| --- | --- | --- |
| CMake | `cmake` | `4.4.3+st.1` |
| 构建执行 | `ninja` | `1.13.2+st.1` |
| Arm GCC、链接器、objcopy、size | `gnu-tools-for-stm32` | `15.3.1+st.1` |
| 检测、下载、校验、回读 | `programmer` | `2.24.0+st.1` |
| GDB | `gnu-gdb-for-stm32` | `15.3.1+st.1` |
| ST-Link GDB Server | `stlink-gdbserver` | `7.14.0+st.2` |

用 Bundle Manager 安装缺失项，也可用 `cube` 命令。以下是按名称请求安装的示例，并不强制特定版本。查阅安装提示及许可，按实际需求选择。只在电脑上编译可先装前三项。

```powershell
cube bundle install cmake ninja gnu-tools-for-stm32
cube bundle install programmer gnu-gdb-for-stm32 stlink-gdbserver
cube bundle list
cube cmake --version
cube ninja --version
```

模板按 `%LOCALAPPDATA%\stm32cube\bundles\工具包名\版本\bin` 布局。生成时优先保留表中版本；找不到且只有一个符合规则的已安装版本时，脚本改用该版本。多个候选或未安装会给出警告，**不等于工具已经装好**。非默认安装位置、后装工具或更新版本，见[版本路径排查](#paths)。其他版本需要自行复测。

<a id="new"></a>
## 3. 从原版 SPL 生成工程

准备 ST 的 [STM32F10x 标准外设库 STSW-STM32054](https://www.st.com/en/embedded-software/stsw-stm32054.html) **V3.5.0**，也可以用自己已有的课程配套原版固件库。不是 STM32CubeF1 HAL，也不是某课精简过的 `Library` 文件夹。将原库解压到仓库外，选择能同时看见 `Libraries` 和 `Project` 的那一层：

```text
STM32F10x_StdPeriph_Lib_V3.5.0/
├── Libraries/
│   ├── CMSIS/CM3/
│   └── STM32F10x_StdPeriph_Driver/
└── Project/STM32F10x_StdPeriph_Template/
```

把下方第一行改成你的真实解压路径。脚本仅在本地生成项目，不下载东西、不接板、不写入原 SDK，也不会覆盖同名工程。

```powershell
$spl = 'D:\SDK\STM32F10x_StdPeriph_Lib_V3.5.0'
powershell.exe -NoProfile -File .\New-Lesson.ps1 -SplRoot $spl -Name '0-1_PC13'
code --profile "STM32F103C8T6-SPL" ".\lessons\0-1_PC13\打开工程.code-workspace"
```

生成成功会打印 `Open:` 和工作区文件。也可双击它，然后选用 `STM32F103C8T6-SPL`。第一次打开新路径时检查当前配置，工作区关联不会跟随 `.code-profile` 跨电脑复制。**不要直接编译仓库根目录或 `template/`**，它们没有完整驱动库。

```text
lessons/0-1_PC13/
├── User/        main.c、stm32f10x_conf.h、中断处理文件
├── System/      自己写的通用模块，如 Delay、Timer
├── Hardware/    LED、Key、OLED 等板级驱动
├── Library/     标准库 .c 和 .h，如 stm32f10x_gpio.c、misc.h
├── Start/       芯片头文件、CMSIS、系统时钟、GNU 启动汇编、链接脚本
├── .vscode/     任务、补全、调试设置和 stm32.ps1
├── CMakeLists.txt
├── CMakePresets.json
├── 打开工程.code-workspace
└── build/       第一次编译后出现，可重新生成
```

公开示例 [User/main.c](template/User/main.c) 让 **PC13** 每约 500 ms 切换一次，适用于带低电平点亮用户灯的核心板。采用开漏输出、2 MHz GPIO 模式，使用 SysTick 轮询延时，不需要另外导入 `Delay.c`。该例假设课程常见的 8 MHz 外部晶振和对应系统时钟设置。换用课程延时库或 RTOS 前，应先移除这段演示延时，避免重复占用 SysTick。

<a id="build"></a>
## 4. 第一次编译

1. 在本课的 `User/main.c` 按 `Ctrl+S` 保存。检查窗口标题是这一课，不是 `lessons` 或外层仓库。
2. **不用插板。** 按 `Ctrl+Shift+B`，默认任务是 `STM32: 编译`。不要点编辑器右上角的“运行 C/C++ 文件”，那不是这个多文件固件项目的构建入口。
3. 终端出现 `编译及向量检查通过` 才表示本次成功。以本次工具链为例，PC13 示例的 BIN 为 1732 字节；换版本、改代码后大小会变，不要求相同。

**找不到“运行任务”？** 按 `Ctrl+P`，在**顶部快速打开框**输入 `task`，再按一次空格。也可用 `Ctrl+Shift+P` 搜索“任务: 运行任务”，或用最上方菜单栏的“终端 → 运行任务…”。不是在底部 PowerShell 里输入 `task`。

<img src="docs/tasks.png" width="602" alt="在 VS Code 快速打开框输入 task 和空格后出现的五个 STM32 任务">

任务排列会随使用记录变化。看名称和旁边的课号，不要按截图里的位置盲选。

| 任务 | 会发生什么 | 需要板子 |
| --- | --- | --- |
| `STM32: 编译` | 配置、增量编译、导出固件、检查栈顶和向量 | 否 |
| `STM32: 重新编译` | 刷新 CMake 缓存并重新编译 | 否 |
| `STM32: 检查 ST-Link 连接` | 枚举探针并读取目标信息，不写固件 | 是 |
| `STM32: 烧录并运行` | 先编译，核对设备，提示确认后写入、验证并复位 | 是 |
| `STM32: 复制为下一课` | 复制当前源码与配置到同级新目录，跳过 `build/` | 否 |
| `STM32: 调试前比对固件` | `F5` 自动调用的隐藏任务，回读并与本课 BIN 对比 | 是 |

| 输出文件 | 用途 |
| --- | --- |
| `build/firmware.elf` | 含调试符号，给 GDB 定位源码与变量 |
| `build/firmware.bin` | 裸固件，烧录任务配合 `0x08000000` 使用 |
| `build/firmware.hex` | 带地址和校验的 Intel HEX，可供其他下载工具使用 |
| `build/firmware.map` | 核对函数、各段和内存占用 |
| `build/compile_commands.json` | C/C++ 扩展读取实际的宏、包含路径和编译选项 |

不用 VS Code 也可以在仓库根目录复现本例的离线编译和检查。最后一条需要 Python 3，是可选项。

```powershell
powershell.exe -NoProfile -File .\lessons\0-1_PC13\.vscode\stm32.ps1 Build
powershell.exe -NoProfile -File .\lessons\0-1_PC13\.vscode\stm32.ps1 Rebuild
python .\.agents\skills\stm32f103c8t6-build\scripts\check_image.py .\lessons\0-1_PC13\build\firmware.hex --base 0x08000000
```

<a id="flash"></a>
## 5. 连接 ST-Link、烧录和观察

**先断电接线。** 这条路线使用一支 ST-Link 和 SWD，不是串口下载。只把核心板 USB 接到电脑通常只是供电。按两端丝印核对，不根据排针顺序或线的颜色猜测。

| ST-Link | STM32F103C8T6 核心板 | 说明 |
| --- | --- | --- |
| GND | GND | 必须共地 |
| SWDIO / DIO | PA13 / SWDIO | 数据 |
| SWCLK / CLK | PA14 / SWCLK | 时钟 |
| VTref / TVCC 或 3V3 | 取决于探针型号 | VTref 是检测输入，接目标 3.3 V 参考。只有确认是供电输出且容量足够、板子没有其他供电时，才可用 3V3 给板子供电。 |

不要把 5 V 接至 3V3 或信号脚，避免双电源回灌。正常从 Flash 启动设 `BOOT0 = 0`。初次实验断开电机、舵机等负载；调试暂停和复位也可能改变外设行为。

1. 确认目标板是 **STM32F103C8T6**，关闭其他占用 ST-Link 的软件和调试会话。打开任务列表，执行 `STM32: 检查 ST-Link 连接`。
2. 脚本要求恰好一支能读出序列号的 ST-Link、器件 ID `0x410`、明确报告的 64 KiB Flash。ID 只代表系列，仍需核对丝印。容量显示为猜测值、多个探针或型号不符时会停止。
3. 执行 `STM32: 烧录并运行`。核对显示的**课名、固件、地址和探针**。确认可以覆盖板上的原程序后在底部终端输入 `Y` 回车；直接回车取消。等待期间若 BIN 改变，脚本会停止。
4. 看到校验成功和已发送复位命令后，再看实际现象。`0-1_PC13` 看板载用户灯，亮灭各约半秒。只有电源灯的板子不能据此判断。跟视频写 PA0 版本时，要换成外接 LED 与限流电阻，并核对课程接线。

**编译通过**说明生成了镜像，**校验通过**说明写入与文件匹配，**外设行为正确**还需要实物验证。修改源码后，只编译不会更新芯片。

> 默认按独立应用从 `0x08000000` 写入，将覆盖所涉及的 Flash 页并请求复位。带 bootloader、预留参数页或需要保留数据的板子不能直接套用。不要为了让脚本通过而去掉容量检查、解除保护或整片擦除。实际操作见 [stm32.ps1](template/.vscode/stm32.ps1)。

<a id="debug"></a>
## 6. 第一次调试

先烧录与本课相同的程序并确认它在运行。使用 [launch.json](template/.vscode/launch.json) 中的 **`STM32: 附加调试 (ST-Link，不烧录)`**，不是“运行 C/C++ 文件”。

1. 在 `while (1)` 中第一处 `wait_half_second();` 按 `F9` 设断点。用循环内的代码，避免错过只执行一次的初始化。
2. `F5` 启动。预任务先构建，再从 `0x08000000` 回读与本次 BIN 等长的数据，比较内容。若不一致，取消调试；确认目标与代码后再单独烧录，不要点“仍然调试”。
3. 附加后可能先停在当前指令。再按 `F5`，等待循环断点。按 `F11` 进入延时函数，用 `F10` 观察局部变量 `ms`，也可以把 `SystemCoreClock` 加到“监视”。
4. `Shift+F11` 跳出函数，`F5` 继续，`Shift+F5` 停止。调试期间的 LED 频率和外设时序不能作为正常运行的依据。

该配置使用 `cppdbg`、Arm GDB、ST-Link GDB Server，端口为 `127.0.0.1:61234`。**F5 不负责下载，也不会自动从 `main` 开头重跑。**

<a id="keil"></a>
## 7. 跟着视频操作

| 老师在 Keil 做的事 | 在这套 VS Code 工程中怎么做 |
| --- | --- |
| 新建 µVision 工程，选芯片、Pack、启动文件 | 第一次用 `New-Lesson.ps1`；后续复制已有工程。模板已经选好 Cortex-M3 和中容量启动文件。 |
| 双击 `.uvprojx`，选 Target | 双击本课的 `打开工程.code-workspace`。一个窗口对应一课。 |
| 新建 Group、Add New Item | 在资源管理器的 `User`、`System`、`Hardware` 等目录新建文件。 |
| Add Existing Files | 把源文件放入参与构建的目录第一层并编译。子目录不会自动收集。 |
| 设置宏和头文件路径 | [CMakeLists.txt](template/CMakeLists.txt) 中的 `target_compile_definitions` 和 `target_include_directories`。 |
| 右键插入 Device header | 在 `.c` 或 `.h` 编辑区右键，选择 `插入 #include "stm32f10x.h"`。 |
| 看声明、找函数实现、回到上一位置 | 鼠标悬停、`F12` 或 `Ctrl+单击`，再按 `Alt+左箭头`。 |
| Build / Rebuild | `Ctrl+Shift+B` / `STM32: 重新编译`。`Ctrl+Shift+M` 查看问题。 |
| 生成 HEX、下载 | 构建自动导出 HEX。下载任务用 BIN，不需要手工选择文件。 |
| Debug、Watch、单步 | `F5` 附加，左侧“运行和调试”看变量、监视和调用堆栈。 |
| 复制上一课、清理输出文件 | `STM32: 复制为下一课`，再手动打开新工程。 |

<a id="edit"></a>
### 右键引用与学习书签

<img src="docs/headers.png" width="309" alt="编辑器右键菜单中的插入芯片头文件和选择工程头文件命令">

- **芯片头文件**：在可编辑的 `.c` 或 `.h` 中右键 → `插入 #include "stm32f10x.h"`。
- **自己的头文件**：右键 → `选择工程头文件...`，输入 `Timer`，选择 `Timer.h`。也可以按 `Ctrl+Shift+P` 搜索 `STM32 SPL`。
- **编辑行为**：插件检查本课的 `Start/stm32f10x.h`，检索五个目录的第一层，避免直接重复引用和自引用，识别常见保护宏。`Ctrl+Z` 可撤销，插件不会替你保存或烧录。[实现与测试](tools/spl-headers/)
- **临时选中整行**：`Ctrl+L`。**持久书签**：安装 Bookmarks 后，`Ctrl+Alt+K` 切换当前行书签，`Ctrl+Alt+J` 上一个，`Ctrl+Alt+L` 下一个。快捷键冲突时搜索 `Bookmarks` 命令。书签位置不随本次配置导出迁移。
- **运行时断点**：`F9` 让调试器在此停下，不用它代替学习书签。没有额外实现自定义多色行标记。

**头文件和源文件是两件事。** 假设要写一个定时器模块，先在 `System` 里建立 `Timer.h` 和 `Timer.c`。在头文件保护宏内声明 `void Timer_Init(void);`，在 `.c` 里实现它，`main.c` 中引用 `Timer.h`。不需要 `#include "Timer.c"`。

| 看到的错误 | 优先检查 |
| --- | --- |
| `Timer.h: No such file or directory` | 头文件是否在本课、文件名和包含路径是否正确 |
| `undefined reference to Timer_Init` | 是否只有声明没有实现、实现文件是否参与编译、名称是否一致 |
| `multiple definition` | 是否同时保留了两份 `Timer.c`、两份中断函数或重复的 `main` |

`User/*.c`、`System/*.c`、`Hardware/*.c`、`Library/*.c` 在下次编译时自动收集；`Start` 仅显式加入一套核心、时钟和启动源码。若新建 `Hardware/Sensor/`，要在 CMake 中同时增加源文件和包含目录，必要时更新补全配置。只改 `includePath` 不会改变链接结果。

<a id="next"></a>
## 8. 复制下一课与迁移已有练习

**从上一课继续**：保存文件，按 `Ctrl+P`，输入 `task` 加空格，选 `STM32: 复制为下一课`。输入 `6-2_定时器外部时钟` 这样的名字。脚本拒绝覆盖，复制五个源码目录、`.vscode`、CMake 文件、工作区和 `.gitignore`，不复制 `build/`。**复制完成后，当前窗口仍是旧课。** 打开新目录的 `打开工程.code-workspace` 再改代码。

**从头开始**：换一个未用过的 `-Name` 再执行 `New-Lesson.ps1`，例如 `2-1_stm32工程模板`。生成的仍是 PC13 演示项目；要做其他实验，先替换演示 `main.c`。这个命令不会生成任何课程答案。

**已有 Keil 标准库作业**：每课先生成独立新工程，保持原来的 `课号_名称`。复制自己写的 `User/main.c`、`System`、`Hardware` 模块，以及其他目录中的自定义 `.c/.h`，再核对中断实现与 `stm32f10x_conf.h`。原工程和新工程互不自动同步，保留原件做对照。

- 不要用 Keil 的 `Start/` 覆盖本模板。ARMASM 的 `AREA`、`DCD` 等语法不适用于 GNU 汇编器。
- 不复制 `Objects/`、`Listings/`、旧的构建缓存或第二份启动文件。`OLED` 的不同接口驱动只留实际使用的一套。
- 先核对一句源码有没有被编进来，再看板上现象。`build/compile_commands.json` 可以搜索 `Timer.c`。`__weak`、内联汇编、串口 `printf` 重定向和依赖空循环的延时可能要针对 GCC 适配。

### 跟课示例：P14 的 TIM 定时中断

打开[视频 P14](https://www.bilibili.com/video/BV1th411z7sn/?p=14)。分 P 编号和工程编号不是同一件事。可以先在 `6-1_定时器定时中断` 验证内部时钟，成功后再复制为 `6-2_定时器外部时钟`。

1. 根据自己的接线先独立验证 OLED。只有 `OLED_Init()` 和空循环不会自动显示计数。新工程默认不带 OLED 驱动，需从自己使用的课程资料导入。
2. 在 `System` 新建 `Timer.c` 和 `Timer.h`。如果自己已写在 `Library`，也会参与编译，保留一套即可。用右键加入芯片头文件，再到 `main.c` 引用 `Timer.h`。
3. 跟老师核对 TIM2 的 APB1 时钟、时钟源、时基、更新标志、更新中断、NVIC 和启动计数。定时器中断函数只定义一次；检查后清除中断挂起标志，显示刷新留给主循环。
4. 向上计数示例：若 **TIM2 输入时钟**确为 72 MHz，`PSC = 7200 - 1`、`ARR = 10000 - 1`，更新频率 `72 000 000 / 7200 / 10000 = 1 Hz`。APB1 有分频时要核对定时器时钟倍频规则，不要直接假定等于 PCLK1。
5. 复制到 `6-2` 后改用外部脉冲输入，按课件和原理图核对 PA0/ETR。此时观察外部事件次数，不再期待每秒自动加一。

### 迁移记录

下面是这套流程实际使用过的 10 个练习名，**是复现记录，不是仓库内附带的课程源码**。数字为当时调试构建的 BIN 字节数，仅供对照。编译成功不代表未完成的练习已有完整功能。

| 原文件夹名 | BIN / B | 观察重点 |
| --- | ---: | --- |
| `2-1_stm32工程模板` | 1324 | 旧练习将 PC13 置高，区别于公开版闪烁程序 |
| `3-1_LED闪烁` | 1508 | PA0、两次 100 ms 延时 |
| `3-2_LED流水灯` | 1588 | PA0 至 PA7；注意整口写入可能影响其他引脚 |
| `3-3_蜂鸣器` | 1484 | PB12、电平与蜂鸣器模块极性 |
| `3-4_按键控制LED` | 1852 | 两个按键分别控制 LED1 翻转和关闭 |
| `3-5_光敏传感器控制蜂鸣器` | 1512 | 检查光敏输入初始化是否真正被调用 |
| `4-1_OLED显示屏` | 4024 | 分段显示、清屏、SCL 与 SDA 接线 |
| `5-1_对射式红外传感器计次` | 4928 | PB14、下降沿、`EXTI15_10_IRQHandler` |
| `5-2_旋转编码器计次` | 5160 | PB0/PB1、双线中断和正反向计数 |
| `6-1_定时器定时中断` | 2056 | 练习进行中，编译记录对应 OLED 初始化阶段 |

## 9. 工程内部与可选技能

| 位置 | 维护时需要知道的事 |
| --- | --- |
| [CMakePresets.json](template/CMakePresets.json) | `f103` 预设、Ninja、独立 `build/` 和构建时的工具路径 |
| [CMakeLists.txt](template/CMakeLists.txt) | Cortex-M3、Thumb、软件浮点、C11、`STM32F10X_MD`、`USE_STDPERIPH_DRIVER`；`-g3 -O0` 便于调试，未使用的函数与数据段在链接时移除 |
| [stm32f103c8.ld](template/Start/stm32f103c8.ld) | 64 KiB Flash、20 KiB SRAM，初始栈顶 `0x20005000`；预留 1 KiB 栈与 512 B 堆，不是运行时峰值 |
| [New-Lesson.ps1](New-Lesson.ps1) | 取 ST 的 `gcc_ride7/startup_stm32f10x_md.s`，补执行段、Thumb 函数标记和 `main` 返回保护。修正旧 CMSIS 三处 `STREX` 内联汇编约束，只改生成副本 |
| [tasks.json](template/.vscode/tasks.json) · [stm32.ps1](template/.vscode/stm32.ps1) | 映射中文任务，检查 BIN 长度、初始栈顶和向量表，隔离构建与硬件操作 |
| [c_cpp_properties.json](template/.vscode/c_cpp_properties.json) · [settings.json](template/.vscode/settings.json) | Arm 模式、补全、`.h` 按 C 解析、CMake 路径、构建前保存 |

标准库目录中存在某个驱动不代表 C8T6 具备那个外设。以器件数据手册、RM0008 和自己板子的原理图为准。准备学习内部 Flash 存储时要先为参数页调整链接边界和镜像检查，不能直接把程序末尾当作空闲数据区。

### 七个可选开发技能

这些是供能读取 `SKILL.md` 的编码助手使用的工作区指引，不是 VS Code 扩展，不参与固件构建。不使用 AI 也可以完成全部开发步骤。使用时把仓库根目录作为助手的工作区，指明具体课号和允许的操作范围。

| 技能 | 适合提出的问题 |
| --- | --- |
| [环境检查](.agents/skills/stm32f103c8t6-env/SKILL.md) | 本机有哪些编译工具？怎样找课程接线图？ |
| [工程迁移](.agents/skills/stm32f103c8t6-project/SKILL.md) | 这份 Keil 工程用了哪些模块？如何保留 SPL 迁移？ |
| [外设配置](.agents/skills/stm32f103c8t6-configure/SKILL.md) | PA0 有没有冲突？TIM2 的输入时钟是多少？ |
| [固件编写](.agents/skills/stm32f103c8t6-firmware/SKILL.md) | 中断和主循环怎样分工？模块接口怎样安排？ |
| [构建核查](.agents/skills/stm32f103c8t6-build/SKILL.md) | 第一个编译错误是什么？HEX 是否越界？ |
| [烧录检查](.agents/skills/stm32f103c8t6-flash/SKILL.md) | 离线检查下载地址与连线，暂时不要连接或写入。 |
| [调试排错](.agents/skills/stm32f103c8t6-debug/SKILL.md) | 中断不进、程序 HardFault，先检查哪些证据？ |

技能中的课号与页码按原配套资料整理，引用的本地资料、其他开发工具示例路径不随仓库安装。若已取得对应资料，可给 [Find-F103.ps1](.agents/skills/stm32f103c8t6-env/scripts/Find-F103.ps1) 传 `-Root '资料根目录' -Lesson 6-1`；不需要上传个人快捷方式。

<a id="faq"></a>
## 10. 遇到问题时先查什么

| 现象 | 排查顺序 |
| --- | --- |
| 已经导入配置，却没有 `STM32:` 任务 | 确认打开的是生成后的某一课，能看到 `.vscode/tasks.json`。`Ctrl+P` 输入 `task` 再加空格。若是受限模式，先检查来源和脚本，只信任已确认的工作区。 |
| 在主机上运行、找不到 `windows.h` 或出现 x86 相关错误 | 检查是否点了“运行 C/C++ 文件”或用了普通 C 的 MinGW。这里用 `Ctrl+Shift+B`，目标是 `arm-none-eabi`。 |
| PowerShell 拒绝执行脚本 | 核实来源并先读脚本。若是下载标记，按 Windows 的文件属性或组织政策处理已核实文件，不要全局放宽执行策略。 |
| `cube` 不存在，或 Ninja / 编译器找不到 | `cube --version`、`cube bundle list`，然后按下表核对路径。装好扩展不等于装好了 CLI 工具。 |
| 能编译但编辑器有红线 | 检查当前配置启用了 Microsoft C/C++。先成功编译一次，再核对 `build/compile_commands.json` 和 `compilerPath`。 |
| 右键没有快速引用命令 | 确认已在当前配置安装 VSIX，打开本课下可编辑的 `.c/.h`，并且 `Start/stm32f10x.h` 存在。重载窗口后搜索 `STM32 SPL`。 |
| 移动工程后出现旧目录报错 | 运行 `STM32: 重新编译`，避免把其他课的缓存搬过来。 |
| 中文注释乱码 | 在右下角通过正确编码重新打开，旧课件可能是 GBK。先确认显示正常，再决定是否转成 UTF-8。 |
| 找不到 ST-Link 或目标容量不符 | 检查数据线、驱动、单支探针、供电共地、SWDIO/SWCLK 和其他调试会话。核对芯片型号，停止写入直到原因明确。 |
| 校验通过但灯没闪 | 看代码控制的是 PA0 还是 PC13、是否低电平点亮、是否误看电源灯，再查 BOOT0、晶振和接线。 |
| `F5` 没有命中断点 | 先看固件比对，再看 GDB 路径和端口。把断点放在会再次执行的循环里；上电初始化可能已经执行完。 |

<a id="paths"></a>
### 工具版本或安装路径变化

先在终端运行 `cube bundle list`。**已有工程只改本课里的文件**，不要为了改版本号重新生成工程覆盖自己的代码。下表链接指向公开模板中的原始配置，便于对照。

| 文件 | 需要核对的值 |
| --- | --- |
| [CMakePresets.json](template/CMakePresets.json) | `environment.PATH` 里的 `gnu-tools-for-stm32` 和 `ninja` 路径 |
| [.vscode/settings.json](template/.vscode/settings.json) | `cmake.cmakePath`，用于 CMake Tools；编译任务本身调用 `cube cmake` |
| [.vscode/c_cpp_properties.json](template/.vscode/c_cpp_properties.json) | `compilerPath` 应指向 `arm-none-eabi-gcc.exe` |
| [.vscode/launch.json](template/.vscode/launch.json) | `miDebuggerPath`、`debugServerPath`、`debugServerArgs` 里 `-cp` 后的 Programmer 目录 |

修改后重新编译，看第一条实质错误。只改补全设置不能修复构建；只改构建配置也不一定能解决调试器找不到的问题。
