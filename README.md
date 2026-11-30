# FFmpeg-nuget-package
[![main](https://github.com/Zerpico/FFmpeg-nuget-package/actions/workflows/package.yml/badge.svg)](https://github.com/Zerpico/FFmpeg-nuget-package/actions/workflows/package.yml)
[![nuget](https://img.shields.io/nuget/v/FFmpeg.runtime.svg)](https://www.nuget.org/packages/FFmpeg.runtime/)  
FFmpeg versions 4.4, 5.1, 6.1, 7.1, 8.1 Auto-Builds nuget package

- [FFmpeg latest release](https://github.com/Zerpico/FFmpeg-nuget-package/releases/latest)
- [FFmpeg nuget package](https://www.nuget.org/packages/FFMpeg.runtime)

## Build

Requires Linux with Docker Engine + Buildx, Git, Bash, Python 3, tar, unzip,
patchelf and binutils.

```bash
bash build.sh --rid linux-x64 --profile compact --print-config
bash build.sh --rid linux-x64 --profile compact --jobs 8
bash build.sh --rid win-x64 --profile compact
bash build.sh --rid linux-arm64 --profile compact
bash pack.sh --version 8.1.3
```

## Related links:
- [FFmpeg homepage](https://ffmpeg.org/)