"""Run blender -b -t 2 --python tools/remaster_jelly.py from the game root."""
import json
import sys
from pathlib import Path

tools = Path(__file__).resolve().parent
sys.path.insert(0, str(tools))
from generate_marine_animals import cephalopod

stats = tools / "marine_original_stats.json"
rows = json.loads(stats.read_text())
new = cephalopod("moon_jelly")
stats.write_text(json.dumps([new if row["species"] == "moon_jelly" else row for row in rows], indent=2))

# Keep the exported mesh inventory and both downstream atlas tiles in sync.
import hashlib
import struct
import bpy

root = tools.parent
raw = (root / "art/species/moon_jelly.glb").read_bytes()
gltf = json.loads(raw[20:20+struct.unpack_from("<I", raw, 12)[0]])
positions = [gltf["accessors"][pr["attributes"]["POSITION"]]
             for mesh in gltf["meshes"] for pr in mesh["primitives"]]
low = [min(a["min"][axis] for a in positions) for axis in range(3)]
high = [max(a["max"][axis] for a in positions) for axis in range(3)]
inventory = tools / "marine_model_stats.json"
models = json.loads(inventory.read_text())
model = next(row for row in models if row["species"] == "moon_jelly")
model.update(triangles=new["triangles"], materials=new["gltf_materials"],
             bones=new["bones"], bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest(),
             animations=new["animations"], mesh_local_bounds_min=low, mesh_local_bounds_max=high,
             mesh_local_dimensions=[round(b-a,6) for a,b in zip(low,high)])
inventory.write_text(json.dumps(models, indent=2))

# Cycles thumbnail produced by Animal.finish(), in the same 64 px tile layout.
tile = bpy.data.images.load("/tmp/pond241_moon_jelly.png")
index = 85 + models.index(model)
for name in ["marine_atlas", "reptile_atlas"]:
    atlas = bpy.data.images.load(str(root / "art" / (name + ".png")))
    width,height = atlas.size
    pixels = list(atlas.pixels[:])
    for row in range(64):
        start = ((height-64*(index//8+1)+row)*width + (index%8)*64)*4
        pixels[start:start+256] = tile.pixels[row*256:row*256+256]
    atlas.pixels[:] = pixels
    atlas.save()
