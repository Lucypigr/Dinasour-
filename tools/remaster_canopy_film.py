"""Usage: python tools/remaster_canopy_film.py old-ground old-flight new-ground new-flight"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import subprocess
import sys
from remaster_canopy import KEYS

old, baseline, new, flight=map(Path,sys.argv[1:5])
plumage='--plumage' in sys.argv[5:]
if plumage:
    from remaster_plumage import KEYS
dest=Path('docs/remaster/plumage' if plumage else 'docs/remaster/canopy')
dest.mkdir(exist_ok=True)
font=ImageFont.truetype('DejaVuSans.ttf',15)
for name,left,right,clips in [
    ('ground',old,new,['idle','walk','eat','rest']),
    ('wings',baseline,flight,['perch','takeoff','flap','glide','land','court','nest'])]:
    cmd=['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','768x270','-r','12',
         '-i','-','-pix_fmt','yuv420p','-crf','15','-movflags','+faststart',str(dest/(name+'.mp4'))]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc:
        for species in KEYS:
            for clip in clips:
                frame=Image.new('RGB',(768,270),'#153338')
                pen=ImageDraw.Draw(frame)
                for i in range(12):
                    for x,folder,label in [(0,left,'Before'),(384,right,'V2 development')]:
                        pen.text((x+10,5),f'{label}   /   {species}   /   {clip}',font=font)
                        frame.paste(Image.open(folder/f'{species}_{clip}_{i:02}.png'),(x,30))
                    proc.stdin.write(frame.tobytes())
    if proc.returncode:sys.exit(proc.returncode)
