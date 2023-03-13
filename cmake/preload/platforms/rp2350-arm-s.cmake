if ("${CMAKE_GENERATOR}" STREQUAL "IAR Embedded Workbench for Arm")
    # Only the IAR toolchain makes sense here, so don't auto-detect GCC or Clang
    if (NOT PICO_DEFAULT_COMPILER)
        set(PICO_DEFAULT_COMPILER "pico_arm_cortex_m33_iar")
    endif ()
else ()
    set(PICO_DEFAULT_GCC_COMPILER "pico_arm_cortex_m33_gcc")
    set(PICO_DEFAULT_CLANG_COMPILER "pico_arm_cortex_m33_clang")
    set(PICO_DEFAULT_COMPILER ${PICO_DEFAULT_GCC_COMPILER})
endif ()
set(PICO_CHIP rp2350)

