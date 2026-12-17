if(BACKTEST_ASAN_UBSAN AND BACKTEST_TSAN)
    message(FATAL_ERROR "AddressSanitizer and ThreadSanitizer require separate builds")
endif()

if((BACKTEST_ASAN_UBSAN OR BACKTEST_TSAN) AND
   NOT CMAKE_CXX_COMPILER_ID MATCHES "^(GNU|Clang|AppleClang)$")
    message(FATAL_ERROR "Sanitizer presets require GCC or Clang")
endif()

# Apply privately to each first-party compiled target, including final executables.
function(backtest_target_defaults target)
    set_target_properties(${target} PROPERTIES
        COMPILE_WARNING_AS_ERROR "${BACKTEST_WARNINGS_AS_ERRORS}"
    )
    if(CMAKE_CXX_COMPILER_ID MATCHES "^(GNU|Clang|AppleClang)$")
        target_compile_options(${target} PRIVATE
            -Wall -Wextra -Wpedantic -Wconversion -Wshadow
            $<$<CONFIG:RelWithDebInfo>:-fno-omit-frame-pointer>
        )
    endif()

    if(BACKTEST_ASAN_UBSAN)
        set(sanitizer -fsanitize=address,undefined)
        target_compile_options(${target} PRIVATE -fno-sanitize-recover=undefined)
    elseif(BACKTEST_TSAN)
        set(sanitizer -fsanitize=thread)
    else()
        return()
    endif()
    target_compile_options(${target} PRIVATE ${sanitizer} -fno-omit-frame-pointer)
    target_link_options(${target} PRIVATE ${sanitizer})
endfunction()
