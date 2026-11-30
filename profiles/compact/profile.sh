# Sourced by build.sh. Component names are FFmpeg configure identifiers.
DECODERS_MODE=all
DEMUXERS_MODE=all
ENCODERS_MODE=allowlist
MUXERS_MODE=allowlist
FILTERS_MODE=allowlist
PROTOCOLS_MODE=allowlist
INDEVS_MODE=allowlist
OUTDEVS_MODE=allowlist
DECODERS_ENABLE=()
DECODERS_DISABLE=(libaom_av1)
DEMUXERS_ENABLE=()
DEMUXERS_DISABLE=()
ENCODERS_DISABLE=()
MUXERS_DISABLE=()
FILTERS_DISABLE=()
PROTOCOLS_DISABLE=()
INDEVS_DISABLE=()
OUTDEVS_DISABLE=()
OUTDEVS_ENABLE=()
HWACCELS_DISABLE=()
# Paths relative to upstream builder/scripts.d: a file selects one recipe,
# a directory ending in / selects every recipe inside. Include dependencies too.
DEPENDENCY_RECIPES=(
    10-mingw.sh 10-mingw-std-threads.sh
    20-libiconv.sh 20-zlib.sh
    25-freetype.sh 25-fribidi.sh 25-libogg.sh 25-libxml2.sh
    25-openssl.sh 25-xz.sh
    35-fontconfig.sh
    45-harfbuzz.sh 45-libunibreak.sh 45-opencl.sh
    50-dav1d.sh 50-libass.sh 50-libmp3lame.sh 50-libopus.sh 50-libvpx.sh
    50-srt.sh 50-svtav1.sh 50-x264.sh 50-x265.sh 50-zimg.sh
    99-rpath.sh
)
source "$PROFILE_DIR/encoders.sh"
source "$PROFILE_DIR/filters.sh"
source "$PROFILE_DIR/formats.sh"
source "$PROFILE_DIR/platforms/$RID.sh"
