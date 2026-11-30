#!/usr/bin/env bash
# Collect installed binaries; only native/ is subsequently shipped in NuGet.
set -Eeuo pipefail

prepare_destination() {
    [[ ! -e "$DEST/native" ]] || {
        echo "Artifacts already exist: $DEST/native" >&2
        return 1
    }
    mkdir -p "$DEST/"{native,tools,licenses,reports}
}

collect_windows() {
    cp "$PREFIX"/bin/*.dll "$DEST/native/"
    cp "$PREFIX"/bin/{ffmpeg,ffprobe}.exe "$DEST/tools/"
    # CLI tools need their own DLL search directory; tools/ is not packaged.
    cp "$DEST"/native/*.dll "$DEST/tools/"
}

collect_linux() {
    # ZIP/NuGet extraction must not depend on preservation of Unix symlinks.
    cp -L "$PREFIX"/lib/*.so* "$DEST/native/"
    cp "$PREFIX"/bin/{ffmpeg,ffprobe} "$DEST/tools/"

    local library executable
    for library in "$DEST"/native/*.so*; do
        patchelf --set-rpath '$ORIGIN' "$library"
        readelf -d "$library" >> "$DEST/reports/elf-dependencies.txt"
        readelf --version-info "$library" >> "$DEST/reports/symbol-versions.txt"
    done
    for executable in "$DEST/tools/ffmpeg" "$DEST/tools/ffprobe"; do
        patchelf --set-rpath '$ORIGIN/../native' "$executable"
    done
}

collect_provenance() {
    cp "$CONFIG" "$DEST/build-info.json"
    cp "$SOURCE"/COPYING* "$DEST/licenses/"
    # Recipes identify source revisions, but do NOT replace dependency licenses
    # or corresponding-source obligations. Review those before publishing.
    cp -R "$SOURCE/builder/scripts.d" "$DEST/licenses/dependency-recipes"
}

main() {
    SOURCE=${1:?Source checkout required}
    DEST=${2:?Destination required}
    RID=${3:?Runtime identifier required}
    CONFIG=${4:?Profile snapshot required}
    PREFIX="$SOURCE/builder/ffbuild/prefix"

    prepare_destination
    case "$RID" in
        win-x64) collect_windows ;;
        linux-x64|linux-arm64) collect_linux ;;
        *) echo "Unsupported RID: $RID" >&2; return 2 ;;
    esac
    collect_provenance
}

main "$@"
