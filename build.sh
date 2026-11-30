#!/usr/bin/env bash
# Entry point: prepare sources, build dependencies, compile FFmpeg, collect files.
set -Eeuo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CATEGORIES=(DECODERS DEMUXERS ENCODERS MUXERS FILTERS PROTOCOLS INDEVS OUTDEVS)

usage() {
    cat <<'HELP'
Usage: bash build.sh --rid RID [options]

  --rid RID         win-x64, linux-x64 or linux-arm64 (required)
  --profile NAME    Component profile (default: compact)
  --jobs N          Parallel jobs for FFmpeg compilation
  --resume          Reuse prepared sources with the same configuration
  --print-config    Print the selected profile without building anything
  -h, --help        Show this help
HELP
}

parse_arguments() {
    RID= PROFILE=compact JOBS= PRINT=0 RESUME=0
    while (($#)); do
        case "$1" in
            --rid) RID=${2:?Missing RID}; shift 2 ;;
            --profile) PROFILE=${2:?Missing profile}; shift 2 ;;
            --jobs) JOBS=${2:?Missing job count}; shift 2 ;;
            --print-config) PRINT=1; shift ;;
            --resume) RESUME=1; shift ;;
            -h|--help) usage; exit 0 ;;
            *) echo "Unknown argument: $1" >&2; return 2 ;;
        esac
    done
}

load_profile() {
    case "$RID" in
        win-x64|linux-x64|linux-arm64) ;;
        *) echo 'A supported --rid is required' >&2; return 2 ;;
    esac
    [[ "$PROFILE" =~ ^[a-zA-Z0-9_-]+$ ]] || {
        echo 'Invalid profile name' >&2; return 2;
    }
    [[ -z "$JOBS" || "$JOBS" =~ ^[1-9][0-9]*$ ]] || {
        echo '--jobs must be a positive integer' >&2; return 2;
    }
    PROFILE_DIR="$ROOT/profiles/$PROFILE"
    source "$PROFILE_DIR/profile.sh"
}

print_configuration() {
    local category
    declare -p RID TARGET PROFILE FFMPEG_REF FFMPEG_COMMIT
    for category in "${CATEGORIES[@]}"; do
        declare -p "${category}_MODE" "${category}_ENABLE" "${category}_DISABLE"
    done
    declare -p DEPENDENCY_RECIPES HWACCELS_DISABLE
}

check_prerequisites() {
    local tool
    for tool in git docker python3 tar xz zip unzip rsync dpkg-parsechangelog sed patchelf readelf cmp timeout xargs; do
        command -v "$tool" >/dev/null || {
            echo "Missing tool: $tool" >&2; return 1;
        }
    done
}

prepare_sources() {
    mkdir -p "$WORK" "$ROOT/artifacts/$RID"
    # Never reset an existing checkout: it may contain useful diagnostics.
    if [[ -e "$SOURCE" ]]; then
        ((RESUME)) || {
            echo 'Source exists; use --resume to retry the same configuration.' >&2
            return 1
        }
    else
        git clone --depth 1 --branch "$FFMPEG_REF" "$FFMPEG_REPOSITORY" "$SOURCE"
    fi
    [[ $(git -C "$SOURCE" rev-parse HEAD) == "$FFMPEG_COMMIT" ]] || {
        echo 'Source commit mismatch' >&2; return 1;
    }
}

save_profile_snapshot() {
    # Snapshot is for provenance and verification; configure flags are applied
    # by scripts/runtime-profile.sh, not generated from this JSON.
    local category mode enable disable
    local -a tokens=(dependency_recipes "${DEPENDENCY_RECIPES[@]}"
        -- hwaccels_disable "${HWACCELS_DISABLE[@]}")
    for category in "${CATEGORIES[@]}"; do
        mode="${category}_MODE"
        enable="${category}_ENABLE[@]"
        disable="${category}_DISABLE[@]"
        tokens+=(-- "${category,,}_mode" "${!mode}")
        tokens+=(-- "${category,,}_enable" "${!enable}")
        tokens+=(-- "${category,,}_disable" "${!disable}")
    done
    export RID TARGET PROFILE FFMPEG_COMMIT PACKAGE_VERSION JOBS
    python3 "$ROOT/scripts/prepare-builder.py" snapshot "$CONFIG.next" "${tokens[@]}"
    if ((RESUME)) && [[ -f "$CONFIG" ]]; then
        cmp -s "$CONFIG" "$CONFIG.next" || {
            echo 'Profile changed; use a separate working directory.' >&2
            return 1
        }
    fi
    mv "$CONFIG.next" "$CONFIG"
}

prepare_upstream_builder() {
    if [[ ! -f "$WORK/prepared" ]]; then
        if grep -q 'FF_CONFIGURE+=" --disable-autodetect' "$SOURCE/builder/build.sh"; then
            echo "Legacy adapted checkout: move $WORK aside before using the new adapter." >&2
            return 1
        fi
        python3 "$ROOT/scripts/prepare-builder.py" "$SOURCE" "$CONFIG"
        touch "$WORK/prepared"
    fi
    [[ -f "$SOURCE/builder/runtime-adapter-version" &&
        $(< "$SOURCE/builder/runtime-adapter-version") == 6 ]] || {
        echo "Legacy checkout: move $WORK aside." >&2; return 1;
    }
}

build_and_collect() {
    # Same final image namespace is used by image creation and upstream build.sh.
    export GITHUB_REPOSITORY="ffmpeg-runtime/$PROFILE"
    bash "$ROOT/scripts/makeimage.sh" "$SOURCE" "$TARGET"
    bash "$SOURCE/builder/build.sh" "$TARGET" gpl-shared runtime
    bash "$ROOT/scripts/collect.sh" "$SOURCE" "$ROOT/artifacts/$RID" "$RID" "$CONFIG"
    echo "Artifacts: $ROOT/artifacts/$RID"
}

main() {
    source "$ROOT/sources.env"
    parse_arguments "$@"
    load_profile
    if ((PRINT)); then
        print_configuration
        return
    fi

    WORK="$ROOT/.work/$RID-$PROFILE"
    SOURCE="$WORK/source"
    CONFIG="$WORK/profile.json"

    check_prerequisites
    prepare_sources
    save_profile_snapshot
    prepare_upstream_builder
    build_and_collect
}

main "$@"
