"""Reproducible allowlisted CC0 import. Inputs: independently downloaded archives and texture files.
No archive code is executed; all members are checked before selected bytes are read."""
import hashlib, json, pathlib, struct, zipfile, sys, io, stat
from PIL import Image, ImageEnhance
root=pathlib.Path(__file__).resolve().parents[1]; src=pathlib.Path(sys.argv[1]); out=root/'art/formal';out.mkdir(exist_ok=True)
urls=json.load(open(src/'urls.json'))
slug={'building':'building-kit','platformer':'platformer-kit-remade','roads':'city-kit-roads','adventure':'ui-pack-adventure','furniture':'furniture-kit','ui':'ui-pack','nature':'nature-kit','survival':'survival-kit','suburban':'city-kit-suburban'}
models={
'building':['column-wide','roof-flat-square','border','floor'],
'suburban':['building-type-a','building-type-b','building-type-d','building-type-g','building-type-h','building-type-i','building-type-j','building-type-m','building-type-n','building-type-p','building-type-q','building-type-s','building-type-u','planter'],
'platformer':['fence-low-straight','flag','ladder','crate'],
'roads':['road-straight','road-side','tile-low','light-curved','dumpster','construction-fence'],
'survival':['structure-roof','structure-canvas','structure-metal-wall','fence-fortified','workbench','signpost','box-open'],
'nature':['tree_palmDetailedTall','crops_bambooStageB','cactus_tall','cliff_cave_rock','lily_large','pot_large','statue_head','sign','stump_roundDetailed','log_large','fence_simpleHigh','fence_gate','bridge_woodNarrow','tent_detailedOpen','rock_largeC'],
}
furniture=['bench','trashcan','tableRound','pottedPlant','kitchenCoffeeMachine','computerScreen','bookcaseOpenLow','kitchenBar','lampRoundFloor','toilet']
ui={'adventure':['panel_brown_dark_corners_a','panel_brown_dark','checkbox_beige_checked','checkbox_beige_empty','progress_green_border','progress_red_border','progress_white_border','scrollbar_brown','minimap_icon_exclamation_yellow'],
'ui':['button_rectangle_depth_border','button_rectangle_border','button_rectangle_depth_line','check_square_color_checkmark','check_square_grey','slide_hangle','slide_horizontal_grey','slide_horizontal_color','arrow_basic_s','icon_cross','icon_checkmark']}
pages={'grass':'grass_ground','mud':'park_dirt','jungle':'forest_floor','desert':'park_sand','alpine':'rock_ground','snow':'snow_01','leaf':'leafy_grass','pavers':'cobblestone_floor_02','boardwalk':'oak_wood_planks','gravel':'gravel','concrete':'concrete_floor_02'}
manifest=[]; zips={}
previous={x['file']:x.get('usage','') for x in json.loads((root/'tools/formal_art_manifest.json').read_text())} if (root/'tools/formal_art_manifest.json').exists() else {}
def sha(b):return hashlib.sha256(b).hexdigest()
def pack(k):
 if k in zips:return zips[k]
 p=src/(k+'.zip');z=zipfile.ZipFile(p);infos=z.infolist()
 assert len(infos)<5000 and sum(i.file_size for i in infos)<150_000_000 and len(set(i.filename for i in infos))==len(infos)
 for i in infos:
  q=pathlib.PurePosixPath(i.filename.replace('\\','/'));assert not q.is_absolute() and '..' not in q.parts and ':' not in str(q) and i.file_size<20_000_000 and not stat.S_ISLNK(i.external_attr>>16)
 assert z.testzip() is None
 license=z.read(next(i.filename for i in infos if i.filename.lower()=='license.txt'));assert b'CC0' in license and b'Kenney' in license
 (out/'licenses').mkdir(exist_ok=True);(out/'licenses'/(k+'.txt')).write_bytes(license)
 zips[k]=(z,sha(p.read_bytes()));return zips[k]
def write(k,name,path,b,original=None,**extra):
 q=out/path;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(b);z,arc=pack(k)
 manifest.append(dict(file=str(q.relative_to(root)),source=name,sha256=sha(b),original_sha256=sha(original if original is not None else b),archive_sha256=arc,bytes=len(b),license='CC0',author='Kenney',page='https://opengameart.org/content/'+slug[k],download=urls[k],**extra))
for k,ns in models.items():
 z,_=pack(k)
 texwritten=False
 for n in ns:
  path=next(x for x in z.namelist() if x.endswith('/'+n+'.glb'));b=z.read(path)
  assert b[:4]==b'glTF';d=json.loads(b[20:20+struct.unpack_from('<I',b,12)[0]])
  assert not any('uri' in x for x in d.get('buffers',[]))
  for m in d.get('images',[]):
   if 'uri' not in m:continue
   assert m['uri']=='Textures/colormap.png'
   if not texwritten:
    t=str(pathlib.PurePosixPath(path).parent / m['uri']); raw=z.read(t)
    im=Image.open(io.BytesIO(raw)).convert('RGBA')
    # Keep palette UVs and texture dimensions, mute fluorescent urban green roofs.
    pix=im.load()
    for y in range(im.height):
     for x in range(im.width):
      r,g,bl,a=pix[x,y]
      if g>r*1.20 and g>bl*1.04:pix[x,y]=(int(r*.88+g*.17),int(g*.76),int(bl*.76),a)
    buf=io.BytesIO();im.save(buf,format='PNG')
    write(k,t,k+'/Textures/colormap.png',buf.getvalue(),raw,usage='shared texture for selected GLBs');texwritten=True
  tris=sum(d['accessors'][p['indices']]['count']//3 for m in d['meshes'] for p in m['primitives'] if 'indices' in p)
  write(k,path,k+'/'+n+'.glb',b,triangles=tris,materials=len(d.get('materials',[])))
  preview=next((x for x in z.namelist() if x.endswith('/'+n+'.png') and 'preview' in x.lower()),None)
  # Store just source renders for building/service icons; prop cards have actual shared viewport.
  if k=='suburban' and n.startswith('building-type') and preview:write(k,preview,'thumbs/'+n+'.png',z.read(preview),usage='service catalog model thumbnail')
z,_=pack('furniture')
for n in furniture:
 for ext in ['obj','mtl']:
  p='Models/'+n+'.'+ext; data=z.read(p); extra={}
  if ext=='obj':
   lines=data.decode('utf-8').splitlines();extra={'triangles':sum(max(0,len(l.split())-3) for l in lines if l.startswith('f ')),'materials':len(set(l.split(maxsplit=1)[1] for l in lines if l.startswith('usemtl ')))}
  write('furniture',p,'furniture/'+n+'.'+ext,data,usage='OBJ visual mesh and material',**extra)
 p='Isometric/'+n+'_NE.png'
 if p in z.namelist() and n in ['bench','trashcan']:write('furniture',p,'thumbs/'+n+'.png',z.read(p),usage='service catalog model thumbnail')
for k,ns in ui.items():
 z,_=pack(k)
 for n in ns:
  p=('PNG/Default/' if k=='adventure' else 'PNG/Green/Default/')+n+'.png';b=z.read(p);assert b[:8]==b'\x89PNG\r\n\x1a\n'
  write(k,p,'ui/'+n+'.png',b,usage='shared UI nine-patch or control icon')
meta=json.load(open(src/'polyhaven.json'))
for k,n in pages.items():
 api=json.load(open(src/(k+'-texture.json')))['Diffuse']['1k']['jpg'];b=(src/(k+'.jpg')).read_bytes()
 assert hashlib.md5(b).hexdigest()==api['md5'] and len(b)==api['size']
 im=Image.open(io.BytesIO(b)).convert('RGB').resize((256,256),Image.Resampling.LANCZOS)
 im=ImageEnhance.Color(im).enhance(.76)
 buf=io.BytesIO();im.save(buf,format='JPEG',quality=86,optimize=True)
 path=out/'terrain'/(k+'.jpg');path.parent.mkdir(exist_ok=True);path.write_bytes(buf.getvalue())
 manifest.append(dict(file=str(path.relative_to(root)),source=n,license='CC0',author=', '.join(meta[n].get('authors',{})) or 'Poly Haven contributors',page='https://polyhaven.com/a/'+n,download=api['url'],source_md5=api['md5'],original_sha256=sha(b),sha256=sha(path.read_bytes()),bytes=path.stat().st_size,usage='world-projected surface texture'))
for entry in manifest:
 if entry['file'] in previous: entry['usage']=previous[entry['file']]
(root/'tools/formal_art_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
print('selected',len(manifest),'bytes',sum(m['bytes'] for m in manifest));print('geometry',sum(m.get('triangles',0) for m in manifest))
import runpy;runpy.run_path(str(root/"tools/grade_formal_art.py"))
