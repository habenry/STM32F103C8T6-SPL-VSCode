# 接手和迁移

## 先识别现有目标

| 证据 | 判定与保留项 |
| --- | --- |
| `.uvprojx` / `.uvproj` | 读 XML 的 Targets、Device、Groups 和源文件，不能仅凭后缀认定 SPL。可能是 HAL 工程。|
| `stm32f10x.h`、`stm32f10x_conf.h`、`RCC_APB2PeriphClockCmd` | SPL；单个 CMSIS 头文件不足以判定使用库。|
| `stm32f1xx_hal.h`、`stm32f1xx_hal_msp.c`、`MX_*_Init` | CubeF1 HAL；`stm32f1xx_ll_*` 和 `LL_*` 则可能有 LL。沿用实际 driver 版本。|
| `.ioc` 加生成目录 | 找真正作为配置源的项目，避免重生成旧拷贝。只有 C 源码时维护手写入口，不反造一份假的 `.ioc`。|
| `*.ld` / `*.sct` / `*.icf`、map | 从当前目标链接命令找到生效文件，确认 bootloader、向量表、参数页和 SRAM。|

## MDK → GCC，保留 SPL

1. 记录原构建尺寸与可观测行为。VS Code 只是编辑器；若只需一键构建，在已有 `tasks.json` 合并调用 UV4 的任务并传递真实退出状态，不覆盖已有任务和调试配置。
2. 确实换工具链才建独立目标，逐项迁移 `.uvprojx` 的有效源文件、包含目录和宏 `STM32F10X_MD;USE_STDPERIPH_DRIVER`。不递归 glob `Start/*.s`。使用 `$r.SPL/Libraries/CMSIS/CM3/DeviceSupport/ST/STM32F10x/startup/gcc_ride7/startup_stm32f10x_md.s` 等 GCC 语法文件，检查实际汇编引用的符号，不把含 `AREA`、`DCD` 的 ARMASM 文件喂给 GNU as。
3. `.ld` 对齐 `.isr_vector` 并 `KEEP`，满足所选启动文件使用的栈顶、`.data` 加载/运行地址、`.bss` 边界和构造函数符号；核实 `SystemInit`、C 运行库初始化、`main` 各自只走一次。注意旧 `core_cm3.c` 内联汇编与编译器约束，优先选匹配的 CMSIS，不拼接两套 core 文件。
4. 替换 `__weak`、段属性、`__align`、printf 重定向和 semihosting 等编译器特性时保持行为；查 `Serial.c` 的 `fputc` 与目标 libc 的 `_write` 钩子。新旧镜像比较向量顺序、时钟和外设时序。详见 [GCC 构建](../../stm32f103c8t6-build/references/gcc.md)。

## SPL → HAL/LL

按协议与硬件依赖拆分。保留数据格式、状态机、寄存器表、单位与超时；把 GPIO、片选、传输、延时、IRQ 适配到当前工程。HAL 工程用 `STM32F103xB` 和 `USE_HAL_DRIVER`（C8 也使用 xB 设备头），GCC 启动常见 `startup_stm32f103xb.s`，实际 Flash 仍限 64 KiB。不要把 `Start/`、SPL 的 `SystemInit`、`Delay.c`、`stm32f10x_it.c` 一起拷进来。先测一个设备 ID 或一条已知帧，再迁移上层逻辑。
