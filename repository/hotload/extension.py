import sys
from pathlib import Path
import importlib

import bpy
import tomllib

class Extension:
    def __init__(self, package):
        self.package = Path(package)
        self.previous = self.fingerprint()
        self.module = self.get_module_name()
        self.type = self.extension_type()
    def register(self):
        self.enable()
        bpy.app.timers.register(self.timer, persistent=True)

    def unregister(self):
        if bpy.app.timers.is_registered(self.timer):
            bpy.app.timers.unregister(self.timer)
        self.disable()

    def get_module_name(self) -> str | None:
        repository = self.package.parent.resolve()
        repo = next((r for r in bpy.context.preferences.extensions.repos if Path(r.directory).resolve() == repository and r.enabled), None)
        return repo and f"bl_ext.{repo.module}.{self.package.name}"
    
    def extension_type(self) -> str | None:
        manifest_file = self.package / "blender_manifest.toml"
        with open(manifest_file, "rb") as f:
            manifest = tomllib.load(f)
        return manifest.get("type")

    def enable(self):
        if self.type == "add-on":
            bpy.ops.preferences.addon_enable(module=self.module)
    def disable(self):
        if self.type == "add-on":
            bpy.ops.preferences.addon_disable(module=self.module)
        self.clear()

    def reload(self):
        self.disable()
        self.enable()

    def clear(self):
        for module in sys.modules.copy():
            if module == self.module or module.startswith(self.module + "."):
                del sys.modules[module]
        importlib.invalidate_caches()

    def fingerprint(self) -> int:
        return hash(frozenset(
            (file.relative_to(self.package), stat.st_size, stat.st_mtime_ns)
            for file in self.package.rglob("*")
            if file.is_file()
            and not {"__pycache__", ".git"}.intersection(file.relative_to(self.package).parts)
            for stat in (file.stat(),)
        ))

    def timer(self):
        try:
            current = self.fingerprint()
            if current != self.previous:
                self.previous = current
                self.reload()
        except Exception:
            import traceback
            traceback.print_exc()
        return 0.25
