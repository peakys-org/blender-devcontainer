import sys
from pathlib import Path
import importlib

import addon_utils
import bpy


class Extension:
    def __init__(self, package):
        self.package = Path(package)
        self.previous = None

    def register(self):
        try:
            self.previous = self.fingerprint()
        except OSError:
            self.previous = None
        bpy.app.timers.register(self.timer, persistent=True)

    def unregister(self):
        if bpy.app.timers.is_registered(self.timer):
            bpy.app.timers.unregister(self.timer)

    def get_module_name(self) -> str | None:
        repository = self.package.parent.resolve()
        repo = next((r for r in bpy.context.preferences.extensions.repos if Path(r.directory).resolve() == repository), None)
        return repo and repo.enabled and f"bl_ext.{repo.module}.{self.package.name}"

    def enable(self):
        module_name = self.get_module_name()
        if module_name is None:
            return
        if module_name in bpy.context.preferences.addons:
            return
        addon_utils.enable(module_name, default_set=True, handle_error=None)

    def reload(self):
        module_name = self.get_module_name()
        if module_name is None:
            return
        if module_name not in bpy.context.preferences.addons:
            return
        addon_utils.disable(module_name, default_set=False)
        self.forget(module_name)
        addon_utils.enable(module_name, default_set=False, handle_error=None)

    def disable(self):
        module_name = self.get_module_name()
        if module_name is None:
            return
        if module_name not in bpy.context.preferences.addons:
            return
        addon_utils.disable(module_name, default_set=True)
        self.forget(module_name)

    @staticmethod
    def forget(module_name):
        for module in sys.modules.copy():
            if module == module_name or module.startswith(module_name + "."):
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
        except OSError:
            return 0.25
        if current != self.previous:
            self.previous = current
            try:
                self.reload()
            except Exception:
                import traceback
                traceback.print_exc()
        return 0.25
