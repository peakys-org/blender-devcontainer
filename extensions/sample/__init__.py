
from . import sample

_modules = (
    sample,
)

def register():
    for module in _modules:
        module.register()

def unregister():
    for module in reversed(_modules):
        module.unregister()
