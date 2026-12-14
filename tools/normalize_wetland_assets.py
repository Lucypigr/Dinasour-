"""Blender re-export of verified Gobkit assets to repair original GLB skin units.
Run from repo root with: blender -b --python tools/normalize_wetland_assets.py -- /path/to/originals
The input directory must contain rockhopper.glb and beaver.glb downloaded from the manifest's exact URLs.
"""
import bpy, os, sys, hashlib
src=sys.argv[sys.argv.index("--")+1]
for key in ["rockhopper","beaver"]:
    path=os.path.join(src,key+".glb")
    print("SOURCE",key,hashlib.sha256(open(path,"rb").read()).hexdigest())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(path))
    bpy.ops.export_scene.gltf(filepath=os.path.abspath("art/species/"+key+".glb"),export_format="GLB",export_animations=True,export_animation_mode="ACTIONS")
