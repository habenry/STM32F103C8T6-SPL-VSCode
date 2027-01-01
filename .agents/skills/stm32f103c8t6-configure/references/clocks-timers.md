# 时钟和定时器

## 先画实际时钟路径

本地 RM0008 Rev 17 §7 是本芯片 RCC，§8 不是。区分上电 HSI、工程配置和最终 `RCC->CFGR.SWS`。SPL 在 `Start/system_stm32f10x.c` 查预处理后生效的 `SystemInit`，HAL 查 `SystemClock_Config()` 及错误处理；`HSE_VALUE` 只描述频率，不会启动晶体。

以实装 8 MHz 晶体、目标 72 MHz 为例：

| 节点 | 设置与结果 |
| --- | --- |
| HSE → PLL → SYSCLK | HSE 不除 2，PLL ×9 → 72 MHz；HSI 经 /2 进 PLL，×16 也只有 64 MHz |
| AHB、APB1、APB2 | /1 得 HCLK 72，/2 得 PCLK1 36，/1 得 PCLK2 72 MHz，分别不超 72/36/72 |
| 定时器内核 | APB 分频=1 时为 PCLK，否则为 2 × PCLK。TIM1 在 APB2，TIM2/3/4 在 APB1，本例都为 72 MHz；USART 不倍频 |
| ADC、USB | ADCCLK 从 PCLK2 /6 得 12 MHz（上限 14）；USB FS 需要精确 48 MHz，本例 PLL /1.5，不能用普通 HSI 代替合格 USB 时钟 |
| Flash | ≤24 MHz 用 0 WS，>24 到 48 用 1 WS，>48 到 72 用 2 WS；按手册处理预取 |

提频前先设等待周期与总线分频；切换前等 HSE/PLL 就绪，配置正在使用的 PLL 前先安全切走并停 PLL。每个等待都有限时和可诊断失败路径。降频先降系统频率后减等待周期。最后读回 SWS、HPRE、PPRE 和 PLL 配置，更新 `SystemCoreClock`、SysTick、串口与定时器。若用 MCO/PA8 观测，先核对复用和输出速率限制。`13-1` 改频时也要处理 `Delay.c` 的固定倍数。

## TIM 计算与启用

内部时钟、向上计数、边沿对齐、RCR=0 时，`tick = TIMCLK/(PSC+1)`，`f_update = tick/(ARR+1)`。PWM1 高有效且未反相时 `duty = CCR/(ARR+1)`。`TIM_CKD_DIVx` 不是计数预分频。中心对齐、外部时钟或重复计数要重新推导，不能直接套这个更新率。

| 72 MHz 示例 | PSC | ARR | CCR / 检查 |
| --- | ---: | ---: | --- |
| 1 ms 更新中断 | 71 | 999 | 1 kHz；每次翻转 GPIO 看到的是 500 Hz |
| `6-3` TIM2_CH1 PA0 | 719 | 99 | 1 kHz，CCR1=25 是 25% |
| `6-4` TIM2_CH2 PA1 | 71 | 19999 | 50 Hz，CCR2=1500 对应 1.5 ms，实际角度范围由舵机校准 |

- PSC、ARR、CCR 都检查 16 位范围。ARR=65535 时不能用 65536 写 CCR 得到全开。相同 TIM 的通道共用 PSC、ARR，1 kHz LED 与 50 Hz 舵机要分开定时器，不能只改通道。先设安全占空比；检查 AF 输出、CCxE、预装载、更新事件与 CEN。TIM1 检查 BDTR.MOE、刹车和互补输出状态。
- `6-1` 更新中断：装入预分频可能先置 UIF，开启中断前清初始标志。检查 UIE、NVIC、`TIM2_IRQHandler`。`6-2` 外部时钟改查输入源和极性，不再套内部 TIMCLK。
- `6-6/6-7` 可用 PA0 信号接 PA6 输入，TIM3 复位从模式下核实 TI1FP1、直接/间接通道与极性，按实际捕获计数算周期和高电平。检查首次无效样本、0 除、超时、溢出和过捕获。不可把 PSC/ARR 的 +1 规则一律套到 CCR 差值。
- `6-8` TIM3 PA6/PA7 编码器与 `5-2` EXTI 方案不同。测量间隔内保证变化小于半个计数范围再作有符号回绕差分；确认每转线数、倍频和减速比，别同时把 TIM3 设为 PWM 基准。
