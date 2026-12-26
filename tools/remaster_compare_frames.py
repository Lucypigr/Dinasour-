"""Compare matched Godot renders from two remaster_species captures."""
from pathlib import Path
import numpy as np, csv, sys
from PIL import Image
base,packed=map(Path,sys.argv[1:3])
expected={}
with (base/'clips.csv').open() as manifest:
 for row in csv.DictReader(manifest):
  for i in range(int(row['frames'])):
   expected[f"{row['species']}_{row['clip']}_{i:02}.png"]=row['species']
assert expected and set(expected)=={f.name for f in packed.glob('*.png')}
per={}
for name,k in expected.items():
 p=base/name
 q=packed/p.name
 if p.read_bytes()==q.read_bytes():
  per.setdefault(k,[]).append((0,0,0))
  continue
 a=np.asarray(Image.open(p).convert('RGB'),np.int16)
 b=np.asarray(Image.open(q).convert('RGB'),np.int16)
 d=np.abs(a-b)
 per.setdefault(k,[]).append((np.mean(d),d.max(),np.count_nonzero(d.max(axis=2)>3)))
with open(sys.argv[3],'w') as f:
 out=csv.writer(f,lineterminator='\n')
 out.writerow(['species','frames','mean_abs_channel_difference','peak_channel_difference','max_pixels_over_3_per_frame'])
 for k,rows in per.items():
  a=np.asarray(rows)
  out.writerow([k,len(rows),round(np.mean(a[:,0]),8),int(max(a[:,1])),int(max(a[:,2]))])
print(len(per),sum(map(len,per.values())))
