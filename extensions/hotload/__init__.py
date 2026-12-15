from . import timer

def register():
    timer.register()

def unregister():
    timer.unregister()

if __name__ == "__main__":
    register()