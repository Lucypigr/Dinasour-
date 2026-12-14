"""Deterministic color grade of selected licensed pixels, preserving UVs/alpha/detail."""
from pathlib import Path
import json,hashlib,math
from PIL import Image
root=Path(__file__).resolve().parents[1]
manifest=root/'tools/formal_art_manifest.json'
rows=json.loads(manifest.read_text())
def clamp(x):return round(max(0,min(255,x)))
def palette(pixel,pack):
 r,g,b,a=pixel
 if a==0 or max(r,g,b)<12:return pixel
 if min(r,g,b)>180 and max(r,g,b)-min(r,g,b)<32:
  return (clamp(r*.77),clamp(g*.73),clamp(b*.65),a)
 if r>g*1.30 and r>b*1.42 and 35<g<190 and pack in ('building','survival','platformer'):
  return (clamp(r*.55+30),clamp(g*.63+23),clamp(b*.67+19),a)
 if g>r*1.1 and g>b*1.1:
  return (clamp(r*.67),clamp(g*.66),clamp(b*.72),a)
 return (clamp(r*.88),clamp(g*.88),clamp(b*.85),a)
def panel(pixel):
 r,g,b,a=pixel
 if not a:return pixel
 if b>r*.91 and g>r:
  v=(r+g+b)/3
  return (clamp(v*.72+18),clamp(v*.64+20),clamp(v*.48+17),a)
 return (clamp(r*.28),clamp(g*.45),clamp(b*.63),a)
def button(pixel):
 r,g,b,a=pixel
 if not a:return pixel
 if g>r*1.25 and g>b*1.1:
  return (clamp(g*.36),clamp(g*.45),clamp(g*.31),a)
 lum=(r+g+b)/3
 return (clamp(lum*.23),clamp(lum*.34),clamp(lum*.25),a)
for row in rows:
 p=root/row['file']; name=p.stem
 if row.get('grade') or not p.is_file():continue
 grade=None
 if '/Textures/' in row['file'] and p.suffix=='.png':
  pack=p.parts[-3];fn=lambda rgba:palette(rgba,pack);grade='forest palette: timber, stone, muted foliage'
 elif '/ui/' in row['file'] and name.startswith('panel_brown_dark'):
  fn=panel;grade='forest panel luminance + warm metal corner grade'
 elif '/ui/' in row['file'] and name.startswith('button_rectangle'):
  fn=button;grade='forest button luminance and muted green trim'
 elif row['file'].endswith('/terrain/grass.jpg'):
  im=Image.open(p).convert('RGB')
  im.putdata([(clamp(r*.82),clamp(g*1.19),clamp(b*.80)) for r,g,b in im.getdata()])
  im.save(p,quality=86,optimize=True);grade='green pasture color grade, original photographic detail'
  row['grade']=grade
  row['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();row['bytes']=p.stat().st_size;continue
 if grade:
  im=Image.open(p).convert('RGBA');im.putdata([fn(px) for px in im.getdata()])
  im.save(p,optimize=True)
  row['grade']=grade;row['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();row['bytes']=p.stat().st_size
manifest.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
