# Тайлы земли и предметы (деревья, кусты, камни) для изометрии игры. 1 клетка = 1 единица Blender.
# Запуск: python3 tools/relief/terrain_tiles.py -- assets/terrain  (нужен bpy: pip install bpy)
import bpy, bmesh, numpy as np, math, mathutils, os, sys
OUT=sys.argv[sys.argv.index('--')+1]
os.makedirs(OUT,exist_ok=True)
rng=np.random.default_rng(5)
S=4.0           # тайл земли = 4x4 клетки
RES=512
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=32; sc.cycles.use_denoising=True
    sc.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(0.80,0.85,0.95,1); bg.inputs[1].default_value=0.45
    sun=bpy.data.lights.new('sun','SUN'); sun.energy=2.6; sun.angle=math.radians(8)
    so=bpy.data.objects.new('sun',sun); so.rotation_euler=(math.radians(40),0,math.radians(-135+180)); sc.collection.objects.link(so)
    return sc
def lin(c): return tuple(max(0,x)**2.2 for x in c)
def periodic_noise(n,scale,seed):
    r=np.random.default_rng(seed); f=np.fft.fftfreq(n)
    fx,fy=np.meshgrid(f,f); k=np.hypot(fx,fy); k[0,0]=1
    spec=(r.standard_normal((n,n))+1j*r.standard_normal((n,n)))*np.exp(-(k*n/scale)**2)
    a=np.real(np.fft.ifft2(spec)); a=(a-a.mean())/a.std(); return a
def color_image(name,base,var,seed,scales=(6,24,80),amp=(1,0.6,0.35)):
    n=512; a=sum(amp[i]*periodic_noise(n,scales[i],seed+i) for i in range(len(scales)))
    a/=a.std()
    rgb=np.clip(np.array(base)[None,None,:]+a[...,None]*np.array(var)[None,None,:],0,1)**2.2
    img=bpy.data.images.new(name,n,n,alpha=False,float_buffer=True)
    px=np.concatenate([rgb,np.ones((n,n,1))],-1)[::-1].ravel()
    img.pixels.foreach_set(px.astype(np.float32)); return img
def mat_img(name,img,rough=0.95):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; t.interpolation='Cubic'
    nt.links.new(t.outputs['Color'],b.inputs['Base Color']); return m
def mat_col(name,c,rough=0.9,var=0.0):
    c=lin(c)
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=rough
    if var>0:
        oi=nt.nodes.new('ShaderNodeObjectInfo'); ramp=nt.nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].color=(*[x*(1-var) for x in c],1); ramp.color_ramp.elements[1].color=(*[min(1,x*(1+var)) for x in c],1)
        nt.links.new(oi.outputs['Random'],ramp.inputs[0]); nt.links.new(ramp.outputs[0],b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value=(*c,1)
    return m
def link(bm,name,mat):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me)
    bpy.context.scene.collection.objects.link(o); me.materials.append(mat)
    for p in me.polygons: p.use_smooth=True
    return o
def ico(bm,loc,r,sq=(1,1,1),sub=1,jit=0.12):
    m=bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    for v in m['verts']:
        v.co=mathutils.Vector((v.co.x*sq[0],v.co.y*sq[1],v.co.z*sq[2]))+mathutils.Vector(rng.normal(0,r*jit,3))+mathutils.Vector(loc)
def cone(bm,loc,r,hgt,segs=4,tilt=0.25):
    m=bmesh.ops.create_cone(bm,cap_ends=False,segments=segs,radius1=r,radius2=0,depth=hgt)
    t=mathutils.Vector((rng.normal(0,tilt),rng.normal(0,tilt),0))
    for v in m['verts']:
        v.co.z+=hgt/2
        v.co+= t*v.co.z
        v.co+=mathutils.Vector(loc)
def wrap_pts(k,margin=0.3):
    """k случайных точек в тайле, с копиями у краёв — тайл бесшовный"""
    pts=rng.uniform(0,S,(k,2)); out=[]
    for p in pts:
        for dx in (-S,0,S):
            for dy in (-S,0,S):
                q=p+(dx,dy)
                if -margin<q[0]<S+margin and -margin<q[1]<S+margin: out.append(q)
    return out
def ground_render(name,base,var,scatter):
    sc=reset()
    img=color_image(name+'_c',base,var,hash(name)%1000)
    bpy.ops.mesh.primitive_plane_add(size=S*3,location=(S/2,S/2,0))
    pl=bpy.context.object
    m=mat_img(name,img)
    # UV так, чтобы картинка повторялась каждые S
    uv=pl.data.uv_layers.active.data
    for loop in pl.data.loops:
        co=pl.data.vertices[loop.vertex_index].co+pl.location
        uv[loop.index].uv=(co.x/S,co.y/S)
    pl.data.materials.append(m)
    scatter()
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=S
    co=bpy.data.objects.new('c',cam); co.location=(S/2,S/2,20); sc.collection.objects.link(co); sc.camera=co
    sc.render.resolution_x=RES; sc.render.resolution_y=RES
    sc.render.filepath=f'{OUT}/ground_{name}.png'; bpy.ops.render.render(write_still=True)
def grass(k,col,h=(0.05,0.12),r=0.012,var=0.25):
    def f():
        bm=bmesh.new()
        for p in wrap_pts(k):
            for _ in range(rng.integers(3,7)):
                cone(bm,(p[0]+rng.normal(0,0.02),p[1]+rng.normal(0,0.02),0),r,rng.uniform(*h),3,0.6)
        link(bm,'grass',mat_col('g',col,0.8,var))
    return f
def pebbles(k,col,rr=(0.01,0.04),var=0.2,name='peb'):
    def f():
        bm=bmesh.new()
        for p in wrap_pts(k):
            r=rng.uniform(*rr); ico(bm,(p[0],p[1],0),r,(1,rng.uniform(0.6,1),0.45),1,0.15)
        link(bm,name,mat_col(name,col,0.85,var))
    return f
def both(*fs):
    def f():
        for g in fs: g()
    return f
def slabs():
    bm=bmesh.new()
    for p in wrap_pts(26):
        r=rng.uniform(0.22,0.5); ico(bm,(p[0],p[1],-r*0.15),r,(1,rng.uniform(0.45,0.9),0.18),3,0.05)
    link(bm,'slab',mat_col('slab',(0.70,0.66,0.58),0.9,0.10))
# ---- земля ----
GROUNDS={
 'plain':  ((0.60,0.48,0.29),(0.05,0.04,0.03), both(grass(260,(0.50,0.46,0.20),(0.03,0.07)),pebbles(260,(0.66,0.60,0.50)))),
 'fertile':((0.47,0.36,0.22),(0.05,0.03,0.02), both(grass(700,(0.32,0.42,0.12),(0.04,0.09)),pebbles(120,(0.58,0.44,0.34)))),
 'pasture':((0.44,0.44,0.18),(0.06,0.05,0.03), grass(1400,(0.40,0.48,0.16),(0.04,0.1))),
 'rock':   ((0.55,0.50,0.40),(0.05,0.05,0.04), both(slabs,grass(450,(0.42,0.42,0.18),(0.03,0.07)),pebbles(300,(0.66,0.62,0.54),(0.01,0.04)))),
 'forest': ((0.30,0.27,0.13),(0.05,0.04,0.02), both(grass(500,(0.25,0.32,0.10),(0.03,0.07)),pebbles(150,(0.38,0.28,0.16),(0.01,0.03)))),
 'scrub':  ((0.52,0.44,0.26),(0.05,0.04,0.03), both(grass(500,(0.42,0.42,0.18),(0.03,0.08)),pebbles(300,(0.62,0.58,0.50)))),
 'sand':   ((0.80,0.70,0.48),(0.04,0.04,0.03), pebbles(80,(0.74,0.66,0.50))),
 'wadi':   ((0.58,0.52,0.42),(0.05,0.05,0.04), pebbles(1600,(0.70,0.66,0.58),(0.015,0.06),0.3)),
 'road':   ((0.72,0.62,0.44),(0.04,0.035,0.03), pebbles(200,(0.74,0.68,0.56),(0.008,0.025))),
 'cliff':  ((0.55,0.50,0.42),(0.04,0.04,0.03), slabs),
}
only=os.environ.get('ONLY')
for name,(b,v,sc_) in GROUNDS.items():
    if only and only!=name: continue
    ground_render(name,b,v,sc_)
# вода: без геометрии, с бликами
def water():
    n=512; a=periodic_noise(n,40,9)*0.6+periodic_noise(n,10,10)*0.4
    rgb=np.clip(np.array([0.22,0.42,0.55])+a[...,None]*np.array([0.03,0.05,0.06]),0,1)
    rgb+=np.clip(a-1.6,0,1)[...,None]*0.5
    from PIL import Image
    Image.fromarray((np.clip(rgb,0,1)*255).astype(np.uint8)).save(f'{OUT}/ground_water.png')
if not only: water()
# ---- предметы в изометрии (прозрачный фон) ----
PX=64/math.sqrt(2)   # точек на единицу по горизонтали
def prop_render(name,build,w=128,h=160,oy=0.0):
    sc=reset(); sc.render.film_transparent=True
    build()
    cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=w/PX
    co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
    co.rotation_euler=(math.radians(60),0,math.radians(45))
    d=co.rotation_euler.to_matrix()@mathutils.Vector((0,0,-1))
    up=co.rotation_euler.to_matrix()@mathutils.Vector((0,1,0))
    # точка (0,0,0) — центр клетки — окажется в точке (w/2, h-oy) картинки
    shift=(h/2-oy)/PX
    co.location=-d*50 + up*(shift)
    sc.render.resolution_x=w; sc.render.resolution_y=h
    sc.render.filepath=f'{OUT}/{name}.png'; bpy.ops.render.render(write_still=True)
def oak(seed):
    def f():
        global rng; rng=np.random.default_rng(seed)
        bm=bmesh.new(); H=rng.uniform(0.55,0.8)
        m=bmesh.ops.create_cone(bm,cap_ends=True,segments=6,radius1=0.06,radius2=0.04,depth=H)
        for v in m['verts']: v.co.z+=H/2
        link(bm,'trunk',mat_col('bark',(0.28,0.21,0.15)))
        bm=bmesh.new()
        for _ in range(rng.integers(5,9)):
            r=rng.uniform(0.2,0.32)
            ico(bm,(rng.normal(0,0.16),rng.normal(0,0.16),H+0.1+rng.normal(0,0.1)),r,(1,1,0.8),2,0.12)
        link(bm,'crown',mat_col('leaf',(0.30,0.36,0.16),0.85,0.2))
    return f
def bush(seed):
    def f():
        global rng; rng=np.random.default_rng(seed)
        bm=bmesh.new()
        for _ in range(rng.integers(3,6)):
            r=rng.uniform(0.11,0.19); ico(bm,(rng.normal(0,0.13),rng.normal(0,0.13),r*0.6),r,(1,1,0.75),2,0.15)
        link(bm,'bush',mat_col('bush',(0.42,0.42,0.20),0.85,0.2))
    return f
def boulder(seed):
    def f():
        global rng; rng=np.random.default_rng(seed)
        bm=bmesh.new()
        for _ in range(rng.integers(1,4)):
            r=rng.uniform(0.12,0.24); ico(bm,(rng.normal(0,0.14),rng.normal(0,0.14),r*0.2),r,(1,rng.uniform(0.6,1),0.6),2,0.12)
        link(bm,'stone',mat_col('stone',(0.66,0.62,0.54),0.9,0.12))
    return f
if not only:
    for i in range(3):
        prop_render(f'oak_{i}',oak(100+i),112,128,24)
        prop_render(f'bush_{i}',bush(200+i),80,64,20)
        prop_render(f'stone_{i}',boulder(300+i),80,64,20)
