# 裸机驱动与启动顺序

示例只展示必要调用，使用工程已有的 `main`、时钟、句柄和错误路径。先核对 `stm32f10x_*.h` 或 `stm32f1xx_hal_*.h`。SPL `GPIO_Pin_13`、HAL `GPIO_PIN_13`、LL `LL_GPIO_PIN_13` 分属不同接口。F1 LL 查具体 `stm32f1xx_ll_bus.h`、`*_gpio.h` 等内联实现；`LL_*_Init` 等全驱动接口还需对应 `.c` 和工程要求的 `USE_FULL_LL_DRIVER`。

## 板载 LED（仅适用于所给原理图）

SPL 预置高电平再启用低速推挽，避免上电闪烁。按工程风格放进板级文件；原 `2-1` 模板已配过 PC13 时修改那一处即可。

```c
#include "stm32f10x.h"

void BoardLed_Init(void)
{
    GPIO_InitTypeDef io;
    RCC_APB2PeriphClockCmd(RCC_APB2Periph_GPIOC, ENABLE);
    GPIO_SetBits(GPIOC, GPIO_Pin_13);
    io.GPIO_Pin = GPIO_Pin_13;
    io.GPIO_Mode = GPIO_Mode_Out_PP;
    io.GPIO_Speed = GPIO_Speed_2MHz;
    GPIO_Init(GPIOC, &io);
}

void BoardLed_Set(uint8_t on)
{
    GPIO_WriteBit(GPIOC, GPIO_Pin_13, on ? Bit_RESET : Bit_SET);
}
```

HAL 在 `MX_GPIO_Init` 中启用 GPIOC 时钟、初值 High、Output Push Pull、Low Speed。应用调用 `HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, on ? GPIO_PIN_RESET : GPIO_PIN_SET)`。已用 CubeMX 引脚标签时沿用生成的 `*_GPIO_Port`、`*_Pin`。闪灯需求写清**翻转间隔**和**完整周期**；例如每 500 ms 翻转一次才是 1 Hz。多任务主循环用无符号差值 `(uint32_t)(now - last) >= interval`，不要阻塞其他输入。

## 中断和定时器

| 情形 | SPL | CubeF1 HAL |
| --- | --- | --- |
| 更新中断 | `TIM_TimeBaseInit` → 清初始更新 → `TIM_ITConfig`、NVIC、`TIM_Cmd`；ISR 检查 `TIM_GetITStatus` 并及时 `TIM_ClearITPendingBit` | 生成初始化后 `HAL_TIM_Base_Start_IT`；IRQ 调 `HAL_TIM_IRQHandler`，`HAL_TIM_PeriodElapsedCallback` 按实例分流 |
| PWM | `TIM_OCStructInit` 后填 PWM 模式、极性、输出和安全初值，再 `TIM_OCxInit`、按需预装载、`TIM_Cmd`；TIM1 需 `TIM_CtrlPWMOutputs` | 初始化不代表输出；`HAL_TIM_PWM_Start(&htim2, TIM_CHANNEL_2)` 成功后再 `__HAL_TIM_SET_COMPARE`，确认 MSP 后初始化配了输出脚 |
| EXTI | 选 AFIO 来源，配置边沿、NVIC，按 line 清挂起 | GPIO EXTI 模式及 NVIC，IRQ 分派至 `HAL_GPIO_EXTI_IRQHandler`，在 `HAL_GPIO_EXTI_Callback` 区分 `GPIO_Pin` |

每个 IRQ 只有一个强定义。IRQ 名从实际启动文件复制，C++ 实现用 `extern "C"`。不要在 IRQ 里忙等、打印长报文、更新整屏或擦写。跨上下文共享的 `volatile` 变量不保证复合操作原子性，按数据所有权使用队列、短临界区或双缓冲。

## ADC1 循环 DMA

先完成[扫描与 DMA 配置](../../stm32f103c8t6-configure/references/adc-dma-irq.md)。SPL 参考 `8-2/Hardware/AD.c`：开 DMA 通道、`ADC_DMACmd`、`ADC_Cmd`，满足上电稳定条件后 `ADC_ResetCalibration` 并等待复位完成，`ADC_StartCalibration` 并等待校准结束，最后软件触发或使能实际触发源。补齐等待超时，不能直接复制无限循环。

HAL 四路扫描，`MX_DMA_Init` 与 `MX_ADC1_Init` 已完成，DMA 两端半字、循环、已链接 ADC1；例子使用 GCC/Keil 可接受的 4 字节对齐缓冲区，宏按实际 CMSIS 版本选用。

```c
__ALIGNED(4) static uint16_t samples[8];

HAL_StatusTypeDef Sampling_Start(void)
{
    HAL_StatusTypeDef rc = HAL_ADCEx_Calibration_Start(&hadc1);
    if (rc != HAL_OK) return rc;
    return HAL_ADC_Start_DMA(&hadc1, (uint32_t *)samples, 8U);
}
```

F1 校准接口是单参数。`HAL_ADC_ConvHalfCpltCallback`、`HAL_ADC_ConvCpltCallback` 分别处理完成的半区，先核对实例。数据会被下一轮覆盖，超出一帧的处理时间时应扩大半区、降采样率或及时复制；回调只置一个标志不足以保护数据。需要回调时检查对应 DMA IRQ。留意 `HAL_ADC_ErrorCallback` 和停止、重启条件。
