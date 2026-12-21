# 3D-вид Гивы в Blender (bpy 5.3: pip install bpy). Сначала relief_to_map.py.
# Запуск: python3 tools/relief/giva_blender.py -- out
import bpy, bmesh, numpy as np, math, sys
from scipy import ndimage as nd
OUT=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'out'
h=np.load('out/h.npy'); T=np.load('out/T.npy'); L=np.load('out/L.npy')
import json
obj=json.load(open('out/objects.json'))
N=140; CELL=10.0; EXAG=3.0; RES=2   # verts per cell
rng=np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
# ---- terrain mesh ----
M=N*RES+1
coords=np.linspace(-0.5,N-0.5,M)
yy,xx=np.meshgrid(coords,coords,indexing='ij')
hz=nd.map_coordinates(h,[yy,xx],order=3,mode='nearest')
det=nd.gaussian_filter(rng.standard_normal((M,M)),1.2); hz=hz+det*0.6
z=(hz-h.min())*EXAG
X=xx*CELL-N*CELL/2; Y=-(yy*CELL-N*CELL/2)
verts=np.stack([X.ravel(),Y.ravel(),z.ravel()],1)
ii=np.arange(M*M).reshape(M,M)
faces=np.stack([ii[:-1,:-1].ravel(),ii[:-1,1:].ravel(),ii[1:,1:].ravel(),ii[1:,:-1].ravel()],1)
me=bpy.data.meshes.new('terrain'); me.from_pydata(verts.tolist(),[],faces.tolist()); me.update()
# colours per terrain type (painterly, warm)
COL={0:(0.52,0.38,0.19),1:(0.24,0.30,0.08),2:(0.38,0.40,0.14),3:(0.50,0.47,0.40),4:(0.16,0.20,0.07),5:(0.33,0.31,0.13),8:(0.42,0.28,0.14)}
rgb=np.zeros((N,N,3))
for t,c in COL.items(): rgb[T==t]=c
for y,x in [(p[1],p[0]) for p in obj['roads']]: rgb[y,x]=(0.68,0.56,0.38)
rgbv=np.stack([nd.map_coordinates(nd.gaussian_filter(rgb[...,k],0.7),[yy,xx],order=1,mode='nearest') for k in range(3)],-1)
n2=nd.gaussian_filter(rng.standard_normal((M,M)),2.0); rgbv*= (1+0.08*n2)[...,None]
ca=me.color_attributes.new('Col','FLOAT_COLOR','POINT')
cols=np.concatenate([np.clip(rgbv.reshape(-1,3),0,1),np.ones((M*M,1))],1)
ca.data.foreach_set('color',cols.ravel())
for p in me.polygons: p.use_smooth=True
ter=bpy.data.objects.new('terrain',me); sc.collection.objects.link(ter)
mat=bpy.data.materials.new('ground'); mat.use_nodes=True
nt=mat.node_tree; bsdf=nt.nodes['Principled BSDF']; bsdf.inputs['Roughness'].default_value=0.95
attr=nt.nodes.new('ShaderNodeAttribute'); attr.attribute_name='Col'
nt.links.new(attr.outputs['Color'],bsdf.inputs['Base Color']); me.materials.append(mat)
def zat(cx,cy):
    return float(nd.map_coordinates(hz,[[cy*RES+0.5*RES],[cx*RES+0.5*RES]],order=1)[0]-h.min())*EXAG
def wpos(cx,cy): return (cx*CELL-N*CELL/2+CELL/2, -(cy*CELL-N*CELL/2+CELL/2))
# ---- scatter: trees, bushes, rocks as merged meshes ----
def make_mat(name,c,r=0.9):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r
    return m
bm_tree=bmesh.new(); bm_trunk=bmesh.new(); bm_bush=bmesh.new(); bm_rock=bmesh.new(); bm_stone=bmesh.new(); bm_roof=bmesh.new()
def add_ico(bm,loc,r,sq=1.0,sub=1):
    m=bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    for v in m['verts']:
        v.co.z*=sq; v.co+= __import__('mathutils').Vector(loc)
        v.co+=__import__('mathutils').Vector(rng.normal(0,r*0.12,3))
def add_box(bm,loc,sx,sy,sz,rot=0):
    m=bmesh.ops.create_cube(bm,size=1)
    import mathutils
    R=mathutils.Matrix.Rotation(rot,4,'Z')
    for v in m['verts']:
        v.co=mathutils.Vector((v.co.x*sx,v.co.y*sy,v.co.z*sz+sz/2)); v.co=R@v.co; v.co+=mathutils.Vector(loc)
cells=np.argwhere(T>=0)
for cy,cx in cells:
    t=T[cy,cx]; x0,y0=wpos(cx,cy)
    if t==4: k=rng.integers(2,4)
    elif t==5: k=rng.integers(1,3)
    elif t==3: k=1 if rng.random()<0.45 else 0
    elif t==2: k=1 if rng.random()<0.08 else 0
    else: k=0
    for _ in range(k):
        px=x0+rng.uniform(-4.5,4.5); py=y0+rng.uniform(-4.5,4.5)
        gz=zat(cx+(px-x0)/CELL,cy-(py-y0)/CELL)
        if t==4 or (t==2):
            r=rng.uniform(2.6,3.8); add_ico(bm_tree,(px,py,gz+r*1.4),r,0.85)
            add_box(bm_trunk,(px,py,gz),0.6,0.6,r*1.2)
        elif t==5:
            r=rng.uniform(1.0,1.8); add_ico(bm_bush,(px,py,gz+r*0.5),r,0.6)
        elif t==3:
            r=rng.uniform(1.0,2.6); add_ico(bm_rock,(px,py,gz+r*0.2),r,0.55,sub=1)
# ---- Saul's tower and a few Iron Age I houses on the summit ----
sy_,sx_=np.unravel_index(h.argmax(),h.shape)
tx,ty=wpos(sx_,sy_); tz=zat(sx_,sy_)
add_box(bm_stone,(tx,ty,tz-1),13,13,9)          # tower ~13x13 m, after Albright
for (ox,oy) in [(-7,-7),(7,-7),(-7,7),(7,7)]: add_box(bm_stone,(tx+ox,ty+oy,tz-1),4,4,11)
for i in range(14):
    a=rng.uniform(0,2*math.pi); d=rng.uniform(25,60)
    px=tx+math.cos(a)*d*0.6; py=ty+math.sin(a)*d
    cxx=(px+N*CELL/2)/CELL-0.5; cyy=(-py+N*CELL/2)/CELL-0.5
    if T[int(round(cyy)),int(round(cxx))]==3: continue
    gz=zat(cxx,cyy); rot=rng.uniform(0,3.14)
    add_box(bm_stone,(px,py,gz-0.5),8,10,3.2,rot); add_box(bm_roof,(px,py,gz+2.7),8.4,10.4,0.5,rot)
for name,bmx,c in [('trees',bm_tree,(0.20,0.26,0.10)),('trunks',bm_trunk,(0.25,0.18,0.12)),('bushes',bm_bush,(0.38,0.38,0.18)),('rocks',bm_rock,(0.66,0.63,0.56)),('stone',bm_stone,(0.72,0.62,0.47)),('roofs',bm_roof,(0.55,0.45,0.30))]:
    m=bpy.data.meshes.new(name); bmx.to_mesh(m); o=bpy.data.objects.new(name,m); sc.collection.objects.link(o); m.materials.append(make_mat(name,c))
# ---- light, sky, camera (same 2:1 isometry as the game) ----
sun=bpy.data.lights.new('sun','SUN'); sun.energy=3.2; sun.angle=math.radians(3)
so=bpy.data.objects.new('sun',sun); so.rotation_euler=(math.radians(62),0,math.radians(-40)); sc.collection.objects.link(so)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.55,0.62,0.72,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.35
cam=bpy.data.cameras.new('cam'); cam.type='ORTHO'; cam.ortho_scale=1800
co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co); sc.camera=co
co.rotation_euler=(math.radians(60),0,math.radians(45))
import mathutils
dirv=co.rotation_euler.to_matrix()@mathutils.Vector((0,0,-1))
co.location=mathutils.Vector((0,0,60))-dirv*3000
cam.clip_end=10000
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.device='CPU'; sc.cycles.use_denoising=True
sc.render.resolution_x=2400; sc.render.resolution_y=1350
sc.view_settings.view_transform='Standard'; sc.view_settings.look='AgX - Medium High Contrast' if False else 'None'
sc.render.filepath=OUT+'/giva_iso.png'
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/giva_relief.blend',compress=True)
bpy.ops.render.render(write_still=True)
print('done')
