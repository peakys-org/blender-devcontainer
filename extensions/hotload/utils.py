from pathlib import Path
import tomllib
import bpy

def iter_extensions(extensions: Path):
    for directory in extensions.iterdir():
        if directory.is_dir() and (directory / "blender_manifest.toml").is_file() and directory.name != __package__:
            yield directory

def get_extension_id(extension: Path):
    with (extension / "blender_manifest.toml").open("rb") as file:
        extension_id = tomllib.load(file)["id"]
    return extension_id

def fingerprint(extension: Path) -> int:
    return hash(frozenset(
        (file.relative_to(extension), stat.st_size, stat.st_mtime_ns)
        for file in extension.rglob("*")
        if file.is_file()
        and not {"__pycache__", ".git"}.intersection(file.relative_to(extension).parts)
        for stat in (file.stat(),)
    ))

def watch(extension: Path, previous: int):
    try:
        current = fingerprint(extension)
    except OSError:
        return 0.25
    if current != previous:
        previous = current
    return 0.25

def uninstall(extensions: Path):
    developing = {get_extension_id(extension) for extension in iter_extensions(extensions)}
    for installed in bpy.context.preferences.extensions:
        if installed.module in developing:
            bpy.ops.preferences.addon_disable(module=installed.module)
            bpy.ops.preferences.addon_remove(module=installed.module)

