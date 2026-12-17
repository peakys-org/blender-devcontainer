import os
from pathlib import Path

import bpy

from . import extension

SELF = Path(__file__).parent.resolve()

extensions: dict[Path, extension.Extension] = {}


def scan() -> set[Path]:
    value = os.getenv("REPOSITORY")
    if not value:
        return set()
    repository = Path(value)
    if not repository.is_dir():
        return set()
    return {
        package.resolve()
        for package in repository.iterdir()
        if package.is_dir()
        and (package / "blender_manifest.toml").is_file()
        and package.resolve() != SELF
    }


def timer():
    try:
        current = scan()
    except OSError:
        return 5.0
    previous = set(extensions)
    for removed in previous - current:
        extensions.pop(removed).unregister()
    for added in current - previous:
        ext = extension.Extension(added)
        ext.register()
        extensions[added] = ext
    if previous != current:
        bpy.ops.extensions.repo_refresh_all()
    return 5.0


def register():
    bpy.app.timers.register(timer, persistent=True)


def unregister():
    if bpy.app.timers.is_registered(timer):
        bpy.app.timers.unregister(timer)
    for ext in extensions.values():
        ext.unregister()
    extensions.clear()
