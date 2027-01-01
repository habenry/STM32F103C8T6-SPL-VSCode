# 镜像与内存检查

1. 取实际生效的 `.sct`、`.ld` 或 `.icf` 和本次 map。检查加载地址（LMA）、运行地址（VMA）、各区末端和空洞。全片主 Flash `[0x08000000,0x08010000)`，SRAM `[0x20000000,0x20005000)`。若程序从 `0x08002000` 开始且 `15-1` 保留最后一页，则可用长度 `0x0800FC00-0x08002000=0xDC00`，不是整片长度。
2. Keil 统计通常 `Code+RO-data+RW-data` 为 ROM，`RW-data+ZI-data` 为静态 RAM；以 `Load Region`、`Execution Region` 和实际栈堆布局复核。GCC 通常 `text+data` 与 `data+bss` 仅作近似，检查 `.noinit`、对齐、保留堆栈与跨区段。`.data` 的初值也占 Flash。AXF/ELF 文件大小含调试信息，不等于烧录量。
3. 向量表应在应用起点，首字是合法的初始 MSP，通常 8 字节对齐，可等于 SRAM 顶。第二字最低位为 1，去掉 Thumb 位后指向实际 `Reset_Handler`。不要把 ELF 的入口字段当作向量第二字。应用有偏移时同时核对引导跳转、`SCB->VTOR`、链接和烧录地址。

## 可选离线预检

在工作区根运行 [check_image.py](../scripts/check_image.py)，只用 Python 3 标准库，不读板、不修改文件。根据实际链接表填写 `--base`，`--limit` 是第一个禁止使用的地址，默认 `0x08010000`。下列两种布局是互斥示例。

```powershell
$check = '.\.agents\skills\stm32f103c8t6-build\scripts\check_image.py'
python $check .\F103App\Project.hex --base 0x08000000
python $check .\BootApp\app.bin --base 0x08002000 --limit 0x0800FC00
```

仅适用于以向量开头、独占完整擦除页、复位代码在本镜像中的单应用。HEX 按记录内的真实地址检查，`--base` 不用于重定位；BIN 不含地址，脚本无法证明选的地址正确。脚本检查首两项、跨度、越界，以及 Intel HEX 的记录长度、校验、重叠与 EOF。非零时停下查原始链接输出。稀疏镜像的跨度和字节数可不同。偏移头、多段组合镜像、RAM 启动等需另审，不能为了通过脚本改向量或放宽保留区。

预检不证明数据完整性、软件型号、剩余 SRAM、下载器擦除范围或实机可启动；仍需核对生成来源、实际 map、下载日志和功能现象。
