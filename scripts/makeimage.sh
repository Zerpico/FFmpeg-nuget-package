#!/usr/bin/env bash
# Build the toolchain and selected dependencies, preserving BuildKit's cache.
# This script does not compile FFmpeg itself or restart the Docker daemon.
set -Eeuo pipefail

save_failure_diagnostics() {
    local status=$?
    if ((status)); then
        docker logs "buildx_buildkit_${NAME}0" > "$DIAGNOSTICS/buildkit.log" 2>&1 || true
        docker inspect "buildx_buildkit_${NAME}0" > "$DIAGNOSTICS/buildkit.json" 2>&1 || true
    fi
    # Keep both builder and registry available for inspection and resume.
    exit "$status"
}

prepare_builder() {
    if ! docker buildx inspect "$NAME" >/dev/null 2>&1; then
        printf '[worker.oci]\n  max-parallelism = 2\n' > "$DIAGNOSTICS/buildkitd.toml"
        docker buildx create --name "$NAME" --driver docker-container \
            --config "$DIAGNOSTICS/buildkitd.toml" --driver-opt network=host
    fi
    docker buildx inspect --bootstrap "$NAME"
}

prepare_registry() {
    # Intermediate images are pushed here so subsequent Docker stages can pull
    # them. Bind only to loopback; BuildKit uses host networking to reach it.
    if ! docker container inspect "$REGISTRY_NAME" >/dev/null 2>&1; then
        docker run -d -p 127.0.0.1:0:5000 --name "$REGISTRY_NAME" registry:2
    fi
    docker start "$REGISTRY_NAME" >/dev/null
    local port
    port=$(docker inspect --format '{{(index (index .NetworkSettings.Ports "5000/tcp") 0).HostPort}}' "$REGISTRY_NAME")
    LOCAL_REGISTRY="127.0.0.1:$port"
    LOCAL_ROOT="$LOCAL_REGISTRY/local"
}

build_image() {
    # Retry connection probes only. A compiler failure must remain a failure.
    local attempt
    for attempt in 1 2 3; do
        if timeout 30s docker buildx inspect "$NAME" >/dev/null; then break; fi
        [[ $attempt != 3 ]] || return 1
        sleep 3
    done
    docker buildx --builder "$NAME" build --progress=plain "$@"
}

build_toolchain_images() {
    if grep -q 'FROM.*base' "images/base-$TARGET/Dockerfile"; then
        build_image --push --tag "$LOCAL_ROOT/base:latest" images/base
    fi
    build_image --push --tag "$LOCAL_ROOT/base-$TARGET:latest" \
        --build-arg GH_REPO="$LOCAL_ROOT" "images/base-$TARGET"
}

build_dependency_image() {
    # Generate against the local toolchain, but retain IMAGE's original name:
    # upstream build.sh subsequently looks up that same final image name.
    REGISTRY_OVERRIDE="$LOCAL_REGISTRY" GITHUB_REPOSITORY=local \
        bash generate.sh "$TARGET" gpl-shared runtime
    build_image --load --tag "$IMAGE" .
}

main() {
    SOURCE=${1:?Source checkout required}
    TARGET=${2:?Upstream target required}
    cd "$SOURCE/builder"
    source util/vars.sh "$TARGET" gpl-shared runtime

    NAME="ffmpeg-runtime-${TARGET}"
    REGISTRY_NAME="${NAME}-registry"
    DIAGNOSTICS="$SOURCE/../diagnostics"
    mkdir -p "$DIAGNOSTICS"
    trap save_failure_diagnostics EXIT

    prepare_builder
    prepare_registry
    build_toolchain_images
    build_dependency_image
}

main "$@"
