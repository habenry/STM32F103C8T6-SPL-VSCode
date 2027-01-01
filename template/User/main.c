/* Standalone smoke test for boards with an active-low user LED on PC13. */
#include "stm32f10x.h"

static void wait_half_second(void)
{
    /* SysTick runs at HCLK; poll its flag without enabling the interrupt. */
    SysTick->LOAD = SystemCoreClock / 1000U - 1U;
    SysTick->VAL = 0U;
    SysTick->CTRL = SysTick_CTRL_CLKSOURCE_Msk | SysTick_CTRL_ENABLE_Msk;
    for (unsigned ms = 0; ms < 500U; ++ms) {
        while ((SysTick->CTRL & SysTick_CTRL_COUNTFLAG_Msk) == 0U) {
        }
    }
    SysTick->CTRL = 0U;
}

int main(void)
{
    SystemCoreClockUpdate();
    RCC_APB2PeriphClockCmd(RCC_APB2Periph_GPIOC, ENABLE);
    GPIO_SetBits(GPIOC, GPIO_Pin_13);
    GPIO_InitTypeDef led = {
        .GPIO_Pin = GPIO_Pin_13,
        .GPIO_Speed = GPIO_Speed_2MHz,
        .GPIO_Mode = GPIO_Mode_Out_OD,
    };
    GPIO_Init(GPIOC, &led);

    while (1) {
        GPIO_ResetBits(GPIOC, GPIO_Pin_13);
        wait_half_second();
        GPIO_SetBits(GPIOC, GPIO_Pin_13);
        wait_half_second();
    }
}
