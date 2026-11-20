if (NOT TARGET pico_platform_panic)
    pico_add_library(pico_platform_panic)

    target_sources(pico_platform_panic INTERFACE
            ${CMAKE_CURRENT_LIST_DIR}/panic.c
            ${CMAKE_CURRENT_LIST_DIR}/custom_panic_function.S
    )

    target_include_directories(pico_platform_panic_headers SYSTEM INTERFACE ${CMAKE_CURRENT_LIST_DIR}/include)

    if (PICO_C_COMPILER_IS_IAR)
        # custom_panic_function.S passes PICO_PANIC_FUNCTION as a macro argument,
        # so when it is defined to be empty (e.g. by pico_minimize_runtime) the
        # IAR assembler warns "Empty macro argument" (Warning[11])
        set_property(TARGET pico_platform_panic APPEND PROPERTY INTERFACE_IAR_ASM_DIAG_SUPPRESS
                "$<$<IN_LIST:PICO_PANIC_FUNCTION=,$<TARGET_PROPERTY:COMPILE_DEFINITIONS>>:11>")
    endif()
endif()
