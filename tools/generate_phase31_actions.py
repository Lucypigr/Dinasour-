"""Author species-specific skeletal gesture loops on the existing rigs in Blender.
Run from root: blender -b -t 2 --python tools/generate_phase31_actions.py
The sidecar preserves original GLBs: Godot reapplies these body-axis offsets to
its imported rest bases. No re-export of the licensed mesh/material/skin.
"""
import bpy, json, math, pathlib
from mathutils import Quaternion, Vector, Matrix
ROOT=pathlib.Path(__file__).resolve().parents[1]
# Anatomical joints, exact names from the existing imported models.
# slots: head, upper neck, trunk/spine, tail base, left/right forelimb or fins, jaw
RIGS={
 "capybara":("head","","body","","leg_f_l","leg_f_r",""),
 "lion":("head","neck","body","tail_1","leg_f_l","leg_f_r",""),
 "tiger":("Head","Spine","Hips","Tail","LeftLegF","RightLegF","Mouth"),
 "elephant":("Head","Spine","Hips","Tail","LeftLegF","RightLegF","Mouth"),
 "wolf":("Head","Neck1","Torso","Tail1","FrontUpperLeg.L","FrontUpperLeg.R",""),
 "fox":("Head","Neck1","Torso","Tail1","FrontUpperLeg.L","FrontUpperLeg.R",""),
 "giraffe":("head","neck","body","tail_1","leg_f_l","leg_f_r",""),
 "koala":("head","neck","body","","armfrontL","armfrontR","jaw"),
 "rockhopper":("head","","mantle","","flipperL","flipperR",""),
 "nile_crocodile":("head","neck","body","tail","legfrontL","legfrontR","jaw"),
 "blacktip_reef_shark":("","","body","tail_1","","",""),
 "trex":("Head","Neck","Torso","Tail1","FrontUpLeg.L","FrontUpLeg.R",""),
 "raptor":("Head","Neck","Torso","Tail1","FrontUpLeg.L","FrontUpLeg.R",""),
 "triceratops":("Head","Neck","Torso","Tail1","FrontUpLeg.L","FrontUpLeg.R",""),
 "brachiosaurus":("head","neck2","body","tail","legfrontL","legfrontR","jaw"),
}
# Staged (not sine-wave retimings) body-frame Euler offsets in degrees:
# each tuple is roll around forward, yaw around up, pitch around lateral.
# Offset size selected conservatively for the coarse skin weights.
def curve(*poses):
 return [[float(i)/(len(poses)-1), *p] for i,p in enumerate(poses)]
Z=(0,0,0)
def gesture(duration, **tracks): return {"duration":duration,"tracks":tracks}
def sniff(a=12):
 return gesture(2.4,head=curve(Z,(0,-8,-a),(0,-5,-a-3),(0,7,-a),(0,9,-a*.5),Z),neck=curve(Z,(0,0,-a*.25),(0,0,-a*.35),(0,0,-a*.25),Z))
def watch(a=16):
 return gesture(3.2,head=curve(Z,(0,-a,4),(0,-a,4),(0,a,5),(0,a,5),Z),neck=curve(Z,(0,-a*.25,2),(0,a*.25,2),Z),tail=curve(Z,(0,8,0),(0,-8,0),Z))
def groom(a=18):
 return gesture(2.6,head=curve(Z,(0,-a,-10),(0,-a-4,-17),(0,-a,-8),(0,-a-4,-17),Z),neck=curve(Z,(0,-a*.35,-4),(0,-a*.35,-4),Z))
def stretch(a=9):
 return gesture(3.1,head=curve(Z,(0,0,-a),(0,0,-a),(0,0,5),Z),body=curve(Z,(0,0,-4),(0,0,-4),(0,0,3),Z),left=curve(Z,(0,0,a),(0,0,a),Z),right=curve(Z,(0,0,a),(0,0,a),Z))
def play(a=12):
 return gesture(2.2,head=curve(Z,(4,-a,-5),(-3,a,3),Z),body=curve(Z,(0,0,-5),(0,0,3),Z),tail=curve(Z,(0,-a,0),(0,a,0),(0,-a,0),Z),left=curve(Z,(0,0,a),Z,Z),right=curve(Z,Z,(0,0,a),Z))
def display(a=13):
 return gesture(2.8,head=curve(Z,(0,0,a),(0,-7,a+4),(0,7,a+3),(0,0,a),Z),neck=curve(Z,(0,0,a*.35),(0,0,a*.35),Z),jaw=curve(Z,(0,0,-a),(0,0,-a),(0,0,-4),Z),tail=curve(Z,(0,-8,0),(0,8,0),Z))
def preen():
 return gesture(3,head=curve(Z,(0,-22,-16),(0,-27,-20),(0,-22,-14),(0,-27,-20),Z),left=curve(Z,(-10,0,0),(-10,0,0),Z))
def shake():
 return gesture(2,head=curve(Z,(0,-9,0),(0,9,0),(0,-9,0),(0,9,0),Z),body=curve(Z,(-4,0,0),(4,0,0),(-4,0,0),(4,0,0),Z),tail=curve(Z,(0,-12,0),(0,12,0),Z))
PROFILES={
 "capybara":{"sniff":sniff(9),"groom":groom(12),"stretch":stretch(6)},
 "lion":{"sniff":sniff(12),"groom":groom(20),"display":display(17),"stretch":stretch(8)},
 "tiger":{"sniff":sniff(12),"groom":groom(16),"display":display(13),"stretch":stretch(8)},
 "elephant":{"watch":watch(9),"display":gesture(3.5,head=curve(Z,(0,0,5),(0,0,8),Z),jaw=curve(Z,(0,0,18),(0,0,24),(0,0,18),Z),tail=curve(Z,(0,12,0),(0,-12,0),Z)),"shake":shake()},
 "wolf":{"sniff":sniff(13),"display":display(12),"play":play(13),"groom":groom(18)},
 "fox":{"sniff":sniff(14),"watch":watch(20),"play":play(15),"groom":groom(16)},
 "giraffe":{"watch":watch(12),"sniff":gesture(3.4,head=curve(Z,(0,4,-12),(0,-4,-18),(0,0,-10),Z),neck=curve(Z,(0,0,-6),(0,0,-9),Z)),"groom":groom(8)},
 "koala":{"groom":groom(12),"watch":watch(12),"stretch":stretch(6)},
 "rockhopper":{"preen":preen(),"display":gesture(2.6,head=curve(Z,(0,0,12),(0,0,12),Z),left=curve(Z,(-17,0,0),(-11,0,0),Z),right=curve(Z,(17,0,0),(11,0,0),Z)),"shake":shake()},
 "nile_crocodile":{"watch":watch(8),"display":display(19),"sniff":sniff(5)},
 "blacktip_reef_shark":{"bank":gesture(2.2,body=curve(Z,(5,-5,0),(9,0,2),(5,5,0),Z),tail=curve(Z,(0,-9,0),(0,9,0),(0,-9,0),Z)), "scan":gesture(3.0,body=curve(Z,(0,-6,0),(0,-6,0),(0,6,0),(0,6,0),Z),tail=curve(Z,(0,8,0),(0,-8,0),Z))},
 "trex":{"display":display(18),"watch":watch(13),"sniff":sniff(8)},
 "raptor":{"display":display(14),"watch":watch(20),"play":play(8)},
 "triceratops":{"display":display(10),"watch":watch(10),"sniff":sniff(12)},
 "brachiosaurus":{"watch":watch(9),"sniff":sniff(8),"display":display(8)},
}
SLOTS=("head","neck","body","tail","left","right","jaw")
AXES=[Vector((0,-1,0)),Vector((0,0,1)),Vector((-1,0,0))]
out={}
for sp,clips in PROFILES.items():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 path=ROOT/('art/capybara.glb' if sp=="capybara" else f'art/species/{sp}.glb')
 bpy.ops.import_scene.gltf(filepath=str(path))
 rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 rig.animation_data_clear()
 mapping=dict(zip(SLOTS,RIGS[sp]))
 out[sp]={}
 for name,clip in clips.items():
  action=bpy.data.actions.new(f"{sp}_p31_{name}")
  rig.animation_data_create();rig.animation_data.action=action
  tracks={}
  for slot,keys in clip["tracks"].items():
   bone=mapping[slot]
   if not bone: continue
   pb=rig.pose.bones.get(bone)
   if pb is None: raise RuntimeError(f"{sp} missing {bone}")
   pb.rotation_mode='QUATERNION'
   axes=[(rig.matrix_world.to_3x3() @ pb.bone.matrix_local.to_3x3()).inverted() @ v for v in AXES]
   for phase,*angles in keys:
    q=Quaternion()
    for axis,angle in zip(axes,angles):q=q @ Quaternion(axis.normalized(),math.radians(angle))
    pb.rotation_quaternion=q
    pb.keyframe_insert(data_path='rotation_quaternion',frame=1+round(phase*clip["duration"]*24),group=bone)
   tracks[bone]=keys
  if not tracks: raise RuntimeError(f"{sp} {name} empty")
  out[sp][name]={"duration":clip["duration"],"tracks":tracks}
  print("AUTHORED",sp,name,len(tracks),flush=True)
  for pb in rig.pose.bones:pb.rotation_quaternion=Quaternion()
(ROOT/'ParkAnimalActionData.gd').write_text('extends RefCounted\n# Generated by tools/generate_phase31_actions.py; authored body-axis offsets.\nconst DATA = '+json.dumps(out,ensure_ascii=False,separators=(',',':'))+'\n')
print("TOTAL",len(out),sum(map(len,out.values())))
