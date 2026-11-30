#!/usr/bin/env bash
# Loaded by the adapted upstream util/vars.sh in both generate.sh and build.sh.
RUNTIME_ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source "$RUNTIME_ROOT/runtime-settings.sh"
PROFILE_DIR="$RUNTIME_ROOT/runtime-profiles/$PROFILE"
source "$PROFILE_DIR/profile.sh"

ffbuild_apply_profile() {
    # Dependency Docker stages keep their upstream GCC toolchain unchanged.
    if [[ "${FFMPEG_COMPILER:-gcc}" == clang ]]; then
        FF_CONFIGURE+=' --cc=/runtime-util/clang-mingw'
        FF_CONFIGURE+=' --cxx=/runtime-util/clang-mingw++'
        FF_CFLAGS+=' -ffunction-sections -fdata-sections'
        FF_CXXFLAGS+=' -ffunction-sections -fdata-sections'
        FF_LDFLAGS+=' -Wl,--gc-sections'
    fi
    # These are applied after all upstream dependency configure flags.
    FF_CONFIGURE+=' --enable-pic --disable-doc --disable-debug'
    if [[ "$RID" != win-x64 ]]; then
        # Static FreeType uses dlopen/dlsym; older glibc needs libdl explicitly.
        FF_LIBS+=' -ldl'
    fi
    ffbuild_component_policy encoders encoder ENCODERS
    ffbuild_component_policy decoders decoder DECODERS
    ffbuild_component_policy muxers muxer MUXERS
    ffbuild_component_policy demuxers demuxer DEMUXERS
    ffbuild_component_policy filters filter FILTERS
    ffbuild_component_policy protocols protocol PROTOCOLS
    ffbuild_component_policy indevs indev INDEVS
    ffbuild_component_policy outdevs outdev OUTDEVS
    local name
    for name in "${HWACCELS_DISABLE[@]}"; do
        FF_CONFIGURE+=" --disable-hwaccel=$name"
    done
}

ffbuild_component_policy() {
    local plural=$1 singular=$2 prefix=$3 mode name
    local -n policy="${prefix}_MODE" enabled="${prefix}_ENABLE" disabled="${prefix}_DISABLE"
    case "$policy" in
        allowlist) FF_CONFIGURE+=" --disable-$plural" ;;
        all) ;;
        *) echo "Invalid component policy: $prefix=$policy" >&2; return 1 ;;
    esac
    for name in "${enabled[@]}"; do FF_CONFIGURE+=" --enable-$singular=$name"; done
    for name in "${disabled[@]}"; do FF_CONFIGURE+=" --disable-$singular=$name"; done
}
