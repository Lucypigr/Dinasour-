"""Blender background script. Refresh only capybara in each historical atlas."""
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root / 'art/capybara.glb'))
scene = bpy.context.scene
for obj in scene.objects:
    if obj.animation_data:
        obj.animation_data_clear()
    if obj.type == 'ARMATURE':
        obj.data.pose_position = 'REST'
    if obj.type == 'MESH':
        for mat in obj.data.materials:
            nodes = mat.node_tree.nodes
            color = nodes.new("ShaderNodeVertexColor")
            color.layer_name = obj.data.color_attributes[0].name
            shader = nodes.get("Principled BSDF")
            mat.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
            shader.inputs["Roughness"].default_value = .9
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = scene.render.resolution_y = 64
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.world = bpy.data.worlds.new('Soft sky')
scene.world.color = (.56,.59,.65)
center = Vector((0,-.08,.32))
bpy.ops.object.camera_add(location=(2.1,-1.6,1.04))
cam = bpy.context.object
cam.rotation_euler = (center-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 1.36
scene.camera = cam
bpy.ops.object.light_add(type='AREA',location=(1,-2,3))
lamp = bpy.context.object
lamp.data.energy = 165
lamp.data.size = 3
lamp.rotation_euler = (center-lamp.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath = '/tmp/pond-capybara.png'
bpy.ops.render.render(write_still=True)
tile = bpy.data.images.load(scene.render.filepath)
for path in (root / 'art').glob('*_atlas.png'):
    atlas = bpy.data.images.load(str(path))
    width,height = atlas.size
    assert width == 512
    pixels = list(atlas.pixels[:])
    for row in range(64):
        start = 4*((height-64+row)*width+128)
        pixels[start:start+256] = tile.pixels[row*256:row*256+256]
    atlas.pixels[:] = pixels
    atlas.save()
