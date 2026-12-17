import os
import traceback
from pathlib import Path

import bpy

from . import extension

SELF = Path(__file__).parent.resolve()

extensions: dict[Path, extension.Extension] = {}


def scan() -> set[Path]:
    repo = os.getenv("REPOSITORY")
    if not repo:
        return set()
    repository = Path(repo)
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
    # Disable removed packages before the refresh drops them from Blender.
    for removed in previous - current:
        ext = extensions.pop(removed)
        ext.unregister()
        try:
            ext.disable()
        except Exception:
            traceback.print_exc()
    if previous != current:
        bpy.ops.extensions.repo_refresh_all()
    for added in current - previous:
        ext = extension.Extension(added)
        ext.register()
        extensions[added] = ext
        try:
            ext.enable()
        except Exception:
            traceback.print_exc()
    return 5.0

def register():
    bpy.app.timers.register(timer, persistent=True)

def unregister():
    if bpy.app.timers.is_registered(timer):
        bpy.app.timers.unregister(timer)
    for ext in extensions.values():
        ext.unregister()
    extensions.clear()
