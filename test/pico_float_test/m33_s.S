/* Trampolines from versions of the functions that use uint64_t to the real ones that use doubles with soft FP ABI */

#include "pico/asm_helper.S"

 pico_default_asm_setup

 extern __aeabi_dadd
 extern __aeabi_dsub
 extern __aeabi_dmul

 regular_func m33cf_dadd
        b       __aeabi_dadd

 regular_func m33cf_dsub
        b       __aeabi_dsub

 regular_func m33cf_dmul
        b       __aeabi_dmul

 end
