# 从复位向量到 HardFault

## 没到 main

1. 看 NRST、供电、BOOT0/BOOT1、引导区与向量。复位取 `0x00000000` 别名的前两字，主 Flash 通常映到 `0x08000000`；有 bootloader 时还要单独检查应用起点、跳转前 MSP、VTOR、挂起中断和 SysTick。见[镜像检查](../../stm32f103c8t6-build/references/image.md)。
2. 捕获复位后尽早读取 `RCC->CSR`（`0x40021024`），在清 RMVF 前保存 IWDG/WWDG、软件、引脚、电源等复位标志；多位可能是累计结果。待机唤醒另看 PWR 及备份域。重复复位先分析周期，别先关掉所有看门狗。
3. 有复位授权时从 `Reset_Handler` 分段观察 `SystemInit`、运行库初始化、`main`、`HAL_Init`、`SystemClock_Config` 和外设初始化。SPL 可能在进 main 前配置 PLL，HAL 常在 main 内。查 RCC_CR 的 HSERDY/PLLRDY 与 CFGR.SWS、Flash 等待周期和时基；卡在超时循环时确认 tick 在推进。
4. 卡在默认处理函数：读 IPSR，外部 IRQn = IPSR-16；异常号小于 16 则是系统异常。按 VTOR + 4 × 异常号查向量和 map 中实际强/弱符号。别仅凭 `main.c` 没有 ISR 就认定中断缺失。

## Cortex-M3 异常现场

尽可能在 `HardFault_Handler` **第一条指令**暂停。先记录 PC、LR、MSP、PSP、xPSR 及下面的 SCB 状态，先不复位、不清粘滞位：

```gdb
info registers
x/wx 0xe000ed08
x/wx 0xe000ed24
x/6wx 0xe000ed28
```

依次是 VTOR、SHCSR，以及 CFSR、HFSR、DFSR、MMFAR、BFAR、AFSR。`HFSR.FORCED` 表示升级异常，要解 CFSR 的 MMFSR/BFSR/UFSR；`VECTTBL` 查取向量。MMFAR/BFAR 分别仅在 CFSR 位 7/15 有效时解释。`PRECISERR` 配合现场 PC 查访存，`IMPRECISERR` 还要回看更早的写操作。检查无效状态/异常返回、未对齐和除零的使能条件。详细位见本地 PM0056 第 4 章。

只有入口 LR 仍是 EXC_RETURN 时才按 bit2 选栈：0 取 MSP，1 取 PSP。读取调试器提供的原始 MSP/PSP；已执行 C 函数序言或嵌套调用时需反汇编还原现场。先确认 SP..SP+31 在可用 SRAM 且无入栈/出栈错误，再读取 `x/8wx <数值栈地址>`。M3 无 FPU，基本帧为 R0、R1、R2、R3、R12、**被打断的 LR、PC、xPSR**。PC 在 `SP+24`，不是 Handler 当前 PC。以该地址在同一镜像查源码与反汇编，关注栈溢出、坏函数指针、失效缓冲区及边界。帧不可信时明确说明，不能据损坏的返回地址直接定根因。
