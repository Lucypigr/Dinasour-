"""Select only licensed files from locally downloaded Kenney archives.
No third party code execution. Pack licenses recorded verbatim."""
import hashlib,json,pathlib,struct,zipfile,sys
from urllib.parse import urlparse
root=pathlib.Path(__file__).resolve().parents[1]
src=pathlib.Path(sys.argv[1])
nature=['tree_default','tree_default_dark','tree_oak','tree_oak_dark','tree_oak_fall','tree_detailed','tree_detailed_dark','tree_pineDefaultA','tree_pineDefaultB','tree_pineTallA','tree_pineTallB','tree_pineTallC','tree_pineRoundA','tree_pineRoundB','tree_tall','tree_thin','plant_bush','plant_bushDetailed','plant_bushLarge','plant_bushSmall','plant_flatShort','plant_flatTall','grass_leafs','grass_leafsLarge','flower_yellowA','flower_purpleA','flower_redB','rock_largeA','rock_largeB','rock_smallA','rock_smallC','rock_tallB','log','mushroom_tanGroup','stone_smallFlatA','bridge_wood']
ui=['minimap_arrow_a','progress_green','progress_background']
manifest=[]
def sha(b):return hashlib.sha256(b).hexdigest()
def open_pack(name):
 p=src/(name+'.zip')
 z=zipfile.ZipFile(p)
 assert sum(i.file_size for i in z.infolist())<100_000_000
 for i in z.infolist():
  f=pathlib.PurePosixPath(i.filename)
  assert not f.is_absolute() and '..' not in f.parts and i.file_size<8_000_000
 license=next(i.filename for i in z.infolist() if i.filename.lower()=='license.txt')
 data=z.read(license)
 assert b'CC0' in data and b'Kenney' in data
 (root/'art/world'/('LICENSE-'+name+'.txt')).write_bytes(data)
 return z,sha(p.read_bytes())
z,archive_sha=open_pack('nature')
for name in nature:
 path=next(i.filename for i in z.infolist() if i.filename.endswith('/'+name+'.glb'))
 b=z.read(path);assert b[:4]==b'glTF'
 n=struct.unpack_from('<I',b,12)[0];d=json.loads(b[20:20+n]);tail=b[20+n:]
 assert not any('uri' in x for x in d.get('buffers',[])+d.get('images',[]))
 for m in d.get('materials',[]):
  p=m.setdefault('pbrMetallicRoughness',{})
  p['metallicFactor']=0.0;p['roughnessFactor']=.91
  color=p.get('baseColorFactor',[1,1,1,1])
  k=m.get('name','').lower()
  # Harmonize plant tones, preserve flower and stone hues; source geometry unchanged.
  if 'leaf' in k or 'grass' in k:
   if color[1]>color[0]*1.1: color=[color[0]*.8,color[1]*.77,color[2]*.58,color[3]]
  p['baseColorFactor']=color
 j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
 out=b'glTF'+struct.pack('<II',2,20+len(j)+len(tail))+struct.pack('<I4s',len(j),b'JSON')+j+tail
 target=root/'art/world'/(name+'.glb');target.write_bytes(out)
 tris=sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes'] for p in m['primitives'] if 'indices' in p)
 manifest.append(dict(file=str(target.relative_to(root)),source=path,archive_sha256=archive_sha,original_sha256=sha(b),sha256=sha(out),bytes=len(out),triangles=tris,materials=len(d.get('materials',[])),license='CC0',author='Kenney',page='https://opengameart.org/content/nature-kit',download='https://opengameart.org/sites/default/files/Nature%20Kit%20%282.1%29.zip'))
z,archive_sha=open_pack('ui-pack-adventure')
for name in ui:
 path='PNG/Default/'+name+'.png'
 if path not in z.namelist():continue
 b=z.read(path);assert b[:8]==b'\x89PNG\r\n\x1a\n'
 target=root/'art/ui'/(name+'.png');target.write_bytes(b)
 manifest.append(dict(file=str(target.relative_to(root)),source=path,archive_sha256=archive_sha,sha256=sha(b),bytes=len(b),license='CC0',author='Kenney',page='https://opengameart.org/content/ui-pack-adventure',download='https://opengameart.org/sites/default/files/kenney_ui-pack-adventure.zip'))
(root/'tools/world_art_manifest.json').write_text(json.dumps(manifest,indent=2))
print(len(manifest),sum(m['bytes'] for m in manifest),sum(m.get('triangles',0) for m in manifest))
