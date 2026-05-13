set(CMAKE_SYSTEM_PROCESSOR cortex-m0plus)

# Specify variables required to configure the EWARM IDE
set(CMAKE_IAR_CHIP_SELECT               "RaspberryPi RP2040")
set(CMAKE_IAR_CORE                      "35")

# No FPU, so the floating-point ABI is always soft, whatever
# PICO_HARD_FLOAT_ABI says (as for GCC), and the PICO_FPU target property
# (see pico_float) must be unset or "soft". Any other value is rejected via a
# reference to a nonexistent target, as generator expressions have no direct
# means of raising an error.
set(CMAKE_IAR_FPU                       "$<$<NOT:$<OR:$<STREQUAL:$<TARGET_PROPERTY:PICO_FPU>,>,$<STREQUAL:$<TARGET_PROPERTY:PICO_FPU>,soft>>>:$<TARGET_PROPERTY:PICO_FPU_must_be_unset_or_soft_on_RP2040,_>>0")
set(CMAKE_IAR_FPU_NR_REGS               "0")

set(CMAKE_IAR_DSP_EXTENSION             "0")
set(CMAKE_IAR_TRUSTZONE                 "0")
set(CMAKE_IAR_TRUSTZONE_MODES           "0")
# No FPU, so predefine __SOFTFP__ for compiler and assembler, as GCC and Clang
# do for -mfloat-abi=soft (IAR itself never defines it)
set(CMAKE_IAR_C_EXTRA_OPTIONS           "-D__SOFTFP__=1")
set(CMAKE_IAR_ASM_EXTRA_OPTIONS         "-D__SOFTFP__=1")
set(CMAKE_IAR_ILINK_KEEP_SYMBOLS        "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,__checksum>")
set(CMAKE_IAR_DO_FILL                   "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,1>")
set(CMAKE_IAR_FILLER_START              "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,0x10000000>")
set(CMAKE_IAR_FILLER_END                "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,0x100000fb>")
set(CMAKE_IAR_CRC_SIZE                  "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,2>")
set(CMAKE_IAR_CRC_INITIAL_VALUE         "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,0xffffffff>")
set(CMAKE_IAR_DO_CRC                    "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,1>")
set(CMAKE_IAR_ILINK_CRC_USE_AS_INPUT    "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,0>")
set(CMAKE_IAR_CRC_ALGORITHM             "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_TARGET_BINARY_TYPE>,no_flash>,,2>")

include(${CMAKE_CURRENT_LIST_DIR}/util/pico_arm_iar_common.cmake)
