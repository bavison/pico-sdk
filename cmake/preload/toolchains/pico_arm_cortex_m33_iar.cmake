set(CMAKE_SYSTEM_PROCESSOR cortex-m33)

# Specify variables required to configure the EWARM IDE
set(CMAKE_IAR_CHIP_SELECT               "RaspberryPi RP2350")
set(CMAKE_IAR_CORE                      "61")

# Floating-point ABI, equivalent to GCC's -mfloat-abi, chosen per executable
# from the PICO_FPU target property (see pico_float):
#   soft   - no VFP instructions, arguments in core registers
#   softfp - VFP instructions, arguments in core registers
#   hard   - VFP instructions, arguments in VFP registers
#   unset  - hard if PICO_HARD_FLOAT_ABI, otherwise softfp (as for GCC)
# Any other value is rejected via a reference to a nonexistent target, as
# generator expressions have no direct means of raising an error.
if (PICO_HARD_FLOAT_ABI)
    set(_PICO_IAR_DEFAULT_FLOAT_ABI hard)
else()
    set(_PICO_IAR_DEFAULT_FLOAT_ABI softfp)
endif()
set(_PICO_IAR_FLOAT_ABI "$<IF:$<STREQUAL:$<TARGET_PROPERTY:PICO_FPU>,>,${_PICO_IAR_DEFAULT_FLOAT_ABI},$<TARGET_PROPERTY:PICO_FPU>>")
set(_PICO_IAR_SOFT "$<STREQUAL:${_PICO_IAR_FLOAT_ABI},soft>")
set(_PICO_IAR_CHECK_FLOAT_ABI "$<$<NOT:$<OR:${_PICO_IAR_SOFT},$<STREQUAL:${_PICO_IAR_FLOAT_ABI},softfp>,$<STREQUAL:${_PICO_IAR_FLOAT_ABI},hard>>>:$<TARGET_PROPERTY:PICO_FPU_must_be_soft_softfp_or_hard_on_RP2350,_>>")
set(CMAKE_IAR_FPU                       "${_PICO_IAR_CHECK_FLOAT_ABI}$<IF:${_PICO_IAR_SOFT},0,6>")
set(CMAKE_IAR_FPU_NR_REGS               "$<IF:${_PICO_IAR_SOFT},0,1>")
# With the VFP enabled, IAR defaults to passing arguments in VFP registers.
# Without it, core registers are the only possibility anyway.
# IAR never predefines __SOFTFP__; define it when the VFP is disabled, as GCC
# and Clang do for -mfloat-abi=soft (but not softfp).
set(CMAKE_IAR_C_EXTRA_OPTIONS           "$<IF:${_PICO_IAR_SOFT},-D__SOFTFP__=1,$<$<STREQUAL:${_PICO_IAR_FLOAT_ABI},softfp>:--aapcs=std>>")
# The assembler has no equivalent of --aapcs, and never predefines
# __ARM_PCS_VFP; define it to match the compiler, so that assembler sources
# can select their calling convention (and AAPCS directive) accordingly.
# Likewise __SOFTFP__, as for the compiler.
# This has to use an extra option as the usual CMAKE_ASM_FLAGS mechanism
# doesn't accept generator expressions.
set(CMAKE_IAR_ASM_EXTRA_OPTIONS         "$<IF:${_PICO_IAR_SOFT},-D__SOFTFP__=1,$<$<STREQUAL:${_PICO_IAR_FLOAT_ABI},hard>:-D__ARM_PCS_VFP=1>>")

set(CMAKE_IAR_DSP_EXTENSION             "1")
set(CMAKE_IAR_TRUSTZONE                 "1")
if (PICO_NO_CMSE)
set(CMAKE_IAR_TRUSTZONE_MODES           "1")  # Non-secure
else()
set(CMAKE_IAR_TRUSTZONE_MODES           "0")  # Secure
endif()

include(${CMAKE_CURRENT_LIST_DIR}/util/pico_arm_iar_common.cmake)
