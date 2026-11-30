#!/usr/bin/env bash
set -Eeuo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$ROOT/sources.env"
VERSION=$PACKAGE_VERSION
if (($#)); then
    [[ $# == 2 && $1 == --version ]] || { echo 'Usage: bash pack.sh [--version VERSION]' >&2; exit 2; }
    VERSION=$2
fi
for file in LICENSE README.md icon.png _._ FFMpeg.runtime.nuspec; do
    [[ -f "$ROOT/$file" ]] || { echo "Missing package file: $file" >&2; exit 1; }
done
for rid in win-x64 linux-x64 linux-arm64; do
    [[ -f "$ROOT/artifacts/$rid/build-info.json" ]] || { echo "Missing artifacts: $rid" >&2; exit 1; }
    [[ -d "$ROOT/artifacts/$rid/native" ]] || exit 1
done
dotnet pack "$ROOT/FFMpeg.runtime.csproj" -c Release -o "$ROOT/publish" -p:PackageVersion="$VERSION"
