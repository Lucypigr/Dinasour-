"""Usage: python tools/remaster_canopy_film.py old-ground old-flight new-ground new-flight"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import subprocess
import sys
from remaster_canopy import KEYS

old, baseline, new, flight=map(Path,sys.argv[1:5])
plumage='--plumage' in sys.argv[5:]
waders='--waders' in sys.argv[5:]
pterosaurs='--pterosaurs' in sys.argv[5:]
marsh='--marsh' in sys.argv[5:]
river="--river" in sys.argv[5:]
crocs="--crocs" in sys.argv[5:]
flood="--flood" in sys.argv[5:]
forest="--forest" in sys.argv[5:]
cats="--cats" in sys.argv[5:]
if cats:
    from remaster_cats import KEYS
elif forest:
    from remaster_forest import KEYS
elif flood:
    KEYS=("green_anaconda","red_ear_slider","polar_bear")
elif crocs:
    KEYS=("nile_crocodile","american_alligator")
elif river:
    KEYS=("eurasian_otter","beaver","platypus")
elif marsh:
    KEYS=('rockhopper','flamingo')
elif pterosaurs:
    from remaster_pterosaurs import KEYS
elif waders:
    from remaster_waders import KEYS
elif plumage:
    from remaster_plumage import KEYS
dest=Path("docs/remaster/cats" if cats else "docs/remaster/forest" if forest else "docs/remaster/flood" if flood else "docs/remaster/crocs" if crocs else "docs/remaster/river" if river else 'docs/remaster/marsh' if marsh else 'docs/remaster/pterosaurs' if pterosaurs else 'docs/remaster/waders' if waders else 'docs/remaster/plumage' if plumage else 'docs/remaster/canopy')
dest.mkdir(exist_ok=True)
font=ImageFont.truetype('DejaVuSans.ttf',15)
groups=[
    ('ground',old,new,['idle','walk','eat','rest']),
    ('wings',baseline,flight,['perch','takeoff','flap','glide','land','court','nest'])]
if forest or cats:groups=groups[:1]
if marsh or river or crocs or flood:
    groups[1]=('pond',baseline,flight,['swim','wade','water_forage','bask'])
if waders:
    groups.append(('pond',Path(sys.argv[6]),Path(sys.argv[7]),['swim','wade','water_forage','bask']))
for name,left,right,clips in groups:
    cmd=['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','768x270','-r','12',
         '-i','-','-pix_fmt','yuv420p','-crf','15','-movflags','+faststart',str(dest/(name+'.mp4'))]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc:
        for species in (KEYS[:2] if waders and name!='ground' else KEYS):
            for clip in clips:
                frame=Image.new('RGB',(768,270),'#153338')
                pen=ImageDraw.Draw(frame)
                for i in range(12):
                    for x,folder,label in [(0,left,'Before'),(384,right,'V2 development')]:
                        pen.text((x+10,5),f'{label}   /   {species}   /   {clip}',font=font)
                        frame.paste(Image.open(folder/f'{species}_{clip}_{i:02}.png'),(x,30))
                    proc.stdin.write(frame.tobytes())
    if proc.returncode:sys.exit(proc.returncode)
