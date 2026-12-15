import bpy

def timer():
    return 1.0

def register():
    bpy.app.timers.register(timer, persistent=True)

def unregister():
    if bpy.app.timers.is_registered(timer):
        bpy.app.timers.unregister(timer)