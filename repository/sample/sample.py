import bpy

class SAMPLE_PT_hello_world(bpy.types.Panel):
    bl_label = __package__
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "Sample"
    def draw(self, context):
        self.layout.label(text="Sample Extension is Rrunning.")

def register():
    bpy.utils.register_class(SAMPLE_PT_hello_world)


def unregister():
    bpy.utils.unregister_class(SAMPLE_PT_hello_world)
