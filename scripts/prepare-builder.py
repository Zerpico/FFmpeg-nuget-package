"""Apply upstream patches, select recipes and install runtime settings."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent


def write_snapshot(destination, tokens):
    """Save recipe selection, compiler settings and component lists."""
    result = {key: os.environ[key] for key in
              ("RID", "TARGET", "PROFILE", "FFMPEG_COMMIT", "PACKAGE_VERSION", "JOBS")}
    result["FFMPEG_COMPILER"] = os.environ.get(
        "FFMPEG_COMPILER", "clang" if result["RID"] == "win-x64" else "gcc")
    if result["FFMPEG_COMPILER"] not in ("gcc", "clang"):
        raise ValueError("FFMPEG_COMPILER must be gcc or clang")
    if result["FFMPEG_COMPILER"] == "clang" and result["RID"] != "win-x64":
        raise ValueError("Clang is currently supported only for win-x64")
    key = None
    for token in tokens:
        if token == "--":
            key = None
        elif key is None:
            key = token
            result[key] = []
        else:
            result[key].append(token)
    Path(destination).write_text(json.dumps(result, indent=2), encoding="utf-8")


def apply_builder_patches(source):
    """Apply numbered patches in order, rejecting unexpected upstream changes."""
    for patch in sorted((ROOT / "patches/builder").glob("*.patch")):
        print(f"Applying builder patch: {patch.name}", flush=True)
        subprocess.run(["git", "apply", "--check", str(patch)], cwd=source, check=True)
        subprocess.run(["git", "apply", str(patch)], cwd=source, check=True)


def configure_dependency_recipes(builder, config):
    """Disable unselected recipes once; retain upstream platform checks."""
    recipes = builder / "scripts.d"
    available = set(recipes.rglob("*.sh"))
    selected = set()
    for entry in config["dependency_recipes"]:
        relative = Path(entry)
        if relative.is_absolute() or ".." in relative.parts:
            raise ValueError(f"Invalid recipe path: {entry}")
        path = recipes / relative
        if entry.endswith("/") and path.is_dir():
            selected.update(path.rglob("*.sh"))
        elif path in available and not entry.endswith("/"):
            selected.add(path)
        else:
            raise ValueError(f"Unknown recipe file or directory: {entry}")

    for path in sorted(available - selected):
        text = path.read_text(encoding="utf-8")
        text, count = re.subn(
            r"^ffbuild_enabled\(\) \{\n.*?^\}",
            "ffbuild_enabled() {\n    return 1 # Not selected by the runtime profile.\n}",
            text, count=1, flags=re.MULTILINE | re.DOTALL)
        if count != 1:
            raise RuntimeError(f"Missing ffbuild_enabled function: {path}")
        path.write_text(text, encoding="utf-8", newline="\n")


def install_runtime_files(builder, config):
    """Copy component profiles and compiler wrappers; write variable settings."""
    shutil.copytree(ROOT / "profiles", builder / "runtime-profiles")
    shutil.copyfile(ROOT / "scripts/runtime-profile.sh", builder / "util/runtime-profile.sh")
    for name in ("clang-mingw", "clang-mingw++"):
        destination = builder / "util" / name
        shutil.copyfile(ROOT / "scripts/clang-mingw-ffmpeg.sh", destination)
        destination.chmod(0o755)
    (builder / "runtime-settings.sh").write_text(
        f'RID={config["RID"]}\nPROFILE={config["PROFILE"]}\n'
        f'FFMPEG_COMPILER={config["FFMPEG_COMPILER"]}\n', encoding="utf-8")
    (builder / "addins/runtime.sh").write_text(
        "#!/bin/bash\n# Component policy is loaded by util/vars.sh.\n", encoding="utf-8")
    if config["JOBS"]:
        path = builder / "build.sh"
        text = path.read_text(encoding="utf-8")
        command = r"make -j\$(nproc) V=1"
        if text.count(command) != 1:
            raise RuntimeError("Unexpected upstream FFmpeg make command")
        path.write_text(text.replace(command, f'make -j{int(config["JOBS"])} V=1'),
                        encoding="utf-8", newline="\n")


def main():
    if sys.argv[1] == "snapshot":
        write_snapshot(sys.argv[2], sys.argv[3:])
        return
    source = Path(sys.argv[1]).resolve()
    builder = source / "builder"
    config = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    apply_builder_patches(source)
    configure_dependency_recipes(builder, config)
    install_runtime_files(builder, config)
    (builder / "runtime-adapter-version").write_text("6\n", encoding="utf-8")


if __name__ == "__main__":
    main()
