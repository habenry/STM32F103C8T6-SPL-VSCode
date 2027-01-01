cmake_minimum_required(VERSION 3.20)
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_ASM_COMPILER arm-none-eabi-gcc)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
project(f103c8t6 LANGUAGES C ASM)

find_program(OBJCOPY arm-none-eabi-objcopy REQUIRED)
find_program(SIZE arm-none-eabi-size REQUIRED)
set(CPU -mcpu=cortex-m3 -mthumb -mfloat-abi=soft)
set(LINKER_SCRIPT "${CMAKE_CURRENT_SOURCE_DIR}/Start/stm32f103c8.ld")

# Each lesson has one main and one medium-density GNU startup file.
file(GLOB SOURCES CONFIGURE_DEPENDS User/*.c System/*.c Hardware/*.c Library/*.c)
add_executable(firmware.elf ${SOURCES} Start/core_cm3.c Start/system_stm32f10x.c
               Start/startup_stm32f10x_md.s)
target_include_directories(firmware.elf PRIVATE Start Library User System Hardware)
target_compile_definitions(firmware.elf PRIVATE STM32F10X_MD USE_STDPERIPH_DRIVER)
set_target_properties(firmware.elf PROPERTIES C_STANDARD 11 C_STANDARD_REQUIRED YES
                      LINK_DEPENDS "${LINKER_SCRIPT}")
# The course OLED power-on delay uses empty loops; keep debug builds unoptimized.
target_compile_options(firmware.elf PRIVATE ${CPU} -g3 -O0 -ffunction-sections -fdata-sections
    "$<$<COMPILE_LANGUAGE:C>:-Wall;-Wextra;-Werror=implicit-function-declaration>")
target_link_options(firmware.elf PRIVATE ${CPU} -nostartfiles --specs=nano.specs --specs=nosys.specs
    "-T${LINKER_SCRIPT}" -Wl,--gc-sections,--print-memory-usage,-Map=firmware.map)
target_link_libraries(firmware.elf PRIVATE m)

# Always refresh both images from the linked ELF, even after a manual file edit.
add_custom_target(images ALL DEPENDS firmware.elf
    BYPRODUCTS firmware.hex firmware.bin
    COMMENT "Exporting firmware.hex and firmware.bin"
    COMMAND ${OBJCOPY} -O ihex firmware.elf firmware.hex
    COMMAND ${OBJCOPY} -O binary firmware.elf firmware.bin
    COMMAND ${SIZE} firmware.elf
    VERBATIM)
