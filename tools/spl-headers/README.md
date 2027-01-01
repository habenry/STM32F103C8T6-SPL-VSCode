# STM32F103 SPL 头文件菜单

在包含 `Start/stm32f10x.h` 的课程工作区内，右键 `.c` 或 `.h` 文件的编辑区：

- **插入 #include "stm32f10x.h"**：加入课程的器件头文件。
- **选择工程头文件...**：从当前课的 Start、Library、User、System、Hardware 目录选择，例如 `Timer.h`。

也可以按 `Ctrl+Shift+P` 搜索 `STM32 SPL`。插入可以撤销，扩展不会自动保存、编译或烧录。

换电脑时，在本文件所在目录的上一级运行：

```powershell
code --profile STM32F103C8T6-SPL --install-extension .\f103-spl-headers-1.0.0.vsix
```
