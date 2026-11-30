#!/usr/bin/env bash
# FFmpeg compiler wrapper: Clang generates code, existing GCC driver
# links against the same MinGW CRT and libstdc++ as the cached dependencies.
set -Eeuo pipefail

main() {
    local compiler=clang gcc=x86_64-w64-mingw32-gcc argument
    [[ ${0##*/} != *++* ]] || { compiler=clang++; gcc=x86_64-w64-mingw32-g++; }
    local compile=0
    for argument in "$@"; do
        case "$argument" in
            -c|-E|-S|--version|-v) compile=1 ;;
        esac
    done
    if ((compile)); then
        local sysroot
        sysroot=$($gcc -print-sysroot)
        exec "$compiler" --target=x86_64-w64-windows-gnu \
            -isystem "$sysroot/usr/x86_64-w64-mingw32/include" "$@"
    fi
    exec "$gcc" "$@"
}

main "$@"
