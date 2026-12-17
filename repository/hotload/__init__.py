from . import repository

def register():
    repository.register()

def unregister():
    repository.unregister()

if __name__ == "__main__":
    register()