import numpy as np, cv2, json, pathlib, subprocess
from PIL import Image
P=pathlib.Path(__file__).resolve().parent
for d in ('textures','animation','shader'): (P/d).mkdir(exist_ok=True)
T=6.4; L=8.; F=64; N=256
rng=np.random.default_rng(1227)
# Integer spatial / temporal modes ensure exact periodicity in x,y,t.
modes=[]
for count,lo,hi,amp in [(9,3,8,.024),(16,9,19,.008),(14,20,37,.0025)]:
 for i in range(count):
  ang=rng.uniform(-1.1,1.1)+(np.pi if i%5==0 else 0)+.65
  k=rng.uniform(lo,hi); kx=int(round(k*np.cos(ang))); ky=int(round(k*np.sin(ang)))
  norm=np.hypot(kx,ky); omega=max(1,round(T*np.sqrt(9.81*2*np.pi*norm/L)/(2*np.pi)))
  modes.append((kx,ky,omega,float(amp*rng.uniform(.55,1.15)),float(rng.uniform(0,2*np.pi))))

def field(n,t):
 y,x=np.mgrid[0:n,0:n].astype(np.float32)/n
 h=np.zeros_like(x); dx=h.copy(); dy=h.copy(); hxx=h.copy(); hyy=h.copy(); hxy=h.copy()
 for kx,ky,m,a,p in modes:
  ph=2*np.pi*(kx*x+ky*y-m*t/T)+p; s=np.sin(ph); c=np.cos(ph); k=2*np.pi*kx/L; q=2*np.pi*ky/L
  h+=a*s; dx+=a*k*c; dy+=a*q*c; hxx-=a*k*k*s; hyy-=a*q*q*s; hxy-=a*k*q*s
 return h,dx,dy,hxx,hyy,hxy

def u8(x): return np.uint8(np.clip(x,0,1)*255+.5)
def rgb(h): return np.array(tuple(bytes.fromhex(h)),np.float32)/255

def caustic(dx,dy,n):
 # Forward splat approximate refracted rays onto a plane; periodic boundaries.
 y,x=np.mgrid[0:n,0:n].astype(np.float32); factor=.43*n/L
 X=x+factor*dx; Y=y+factor*dy; ix=np.floor(X).astype(int); iy=np.floor(Y).astype(int); fx=X-ix; fy=Y-iy
 acc=np.zeros(n*n)
 for ox,oy,w in [(0,0,(1-fx)*(1-fy)),(1,0,fx*(1-fy)),(0,1,(1-fx)*fy),(1,1,fx*fy)]:
  acc+=np.bincount((((iy+oy)%n)*n+(ix+ox)%n).ravel(),weights=w.ravel(),minlength=n*n)
 z=acc.reshape(n,n).astype(np.float32)
 z=cv2.GaussianBlur(np.pad(z,3,mode='wrap'),(5,5),.7)[3:-3,3:-3]
 return np.clip((z-.65)/2.2,0,1)**1.25

def get(n,t):
 h,dx,dy,_,_,_=field(n,t); nn=np.sqrt(1+dx*dx+dy*dy)
 normal=np.stack((-dx/nn,-dy/nn,1/nn),-1); c=caustic(dx,dy,n)
 return h,normal,c

def colors(h,norm,c,depth=None):
 if depth is None: depth=np.full(h.shape,.9,np.float32)
 # color artistic sRGB for baked preview only
 sh=rgb('A2DED1'); mid=rgb('67C8C8'); deep=rgb('104B70'); a=np.clip(depth/.9,0,1)[...,None]; b=(1-np.exp(-np.maximum(depth-.9,0)/2.8))[...,None]
 col=(sh*(1-a)+mid*a)*(1-b)+deep*b
 light=np.array([-.39,-.48,.786]); diffuse=np.sum(norm*light,axis=-1)
 # specular proxy for top-down view
 half=np.array([-.39,-.48,1.786]); half/=np.linalg.norm(half)
 spec=np.maximum(0,np.sum(norm*half,axis=-1))**62
 col=col*(.78+.24*diffuse[...,None]+.24*h[...,None])
 col+=c[...,None]**1.35*np.exp(-depth[...,None]/2.8)*rgb('C8EDE4')*.48
 col+=spec[...,None]*.25*rgb('EDF9F4')
 return u8(col)

def save(name,a): Image.fromarray(a).save(P/name)
H,No,C=get(1024,0); save('textures/sea_normal_1024.png',u8(No*.5+.5)); save('textures/sea_height_1024.png',np.uint16(np.clip(H/.60+.5,0,1)*65535+.5)); save('textures/sea_caustics_1024.png',u8(C)); save('textures/sea_aqua_1024.png',colors(H,No,C))
# independent fine normal texture, same world repeat, high band only
allm=modes.copy(); modes[:]=modes[-14:]; _,fine,_=get(1024,0); save('textures/sea_micro_normal_1024.png',u8(fine*.5+.5)); modes[:]=allm
# atlases top-left row-major, no duplicate endpoint
atl={k:np.empty((8*N,8*N,3),np.uint8) if k in ('color','normal') else np.empty((8*N,8*N),np.uint8) for k in ('color','normal','height','caustics')}
frames=[]; gradframes=[]
for i in range(F):
 h,no,c=get(N,i*T/F); color=colors(h,no,c); y=i//8*N; x=i%8*N
 for k,v in [('color',color),('normal',u8(no*.5+.5)),('height',u8(h/.60+.5)),('caustics',u8(c))]: atl[k][y:y+N,x:x+N]=v
 # 2x spatial repeat for separate depth transition sample
 hh=np.tile(h,(2,2)); nn=np.tile(no,(2,2,1)); cc=np.tile(c,(2,2)); yy,xx=np.mgrid[0:2*N,0:2*N].astype(np.float32)/ (2*N)
 depth=.15+5.7*yy**1.25+.13*np.sin(xx*2*np.pi*2)*np.sin(yy*np.pi)
 gradframes.append(colors(hh,nn,cc,depth)); frames.append(color)
for k,a in atl.items(): save('animation/sea_'+k+'_atlas_8x8.png',a)
# Smooth preview using interpolation of adjacent baked frames; mp4 at 30fps
for name,fs in [('aqua_ripple_preview',frames),('aqua_depth_preview',gradframes)]:
 n=fs[0].shape[0]; out=P.parent/(name+'.mp4'); cmd=['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{n}x{n}','-r','30','-i','-','-an','-c:v','libx264','-pix_fmt','yuv420p','-crf','17','-movflags','+faststart',str(out)]
 proc=subprocess.Popen(cmd,stdin=subprocess.PIPE)
 for j in range(F*3):
  i=j//3; frac=(j%3)/3; a=cv2.addWeighted(fs[i],1-frac,fs[(i+1)%F],frac,0); proc.stdin.write(a.tobytes())
 proc.stdin.close(); assert proc.wait()==0
save('../aqua_water_preview.png',gradframes[0])
# GIF preview (same loop, actual frames)
imgs=[Image.fromarray(x).resize((320,320),Image.Resampling.BICUBIC) for x in gradframes[::2]]
imgs[0].save(P.parent/'aqua_water_loop.gif',save_all=True,append_images=imgs[1:],duration=200,loop=0,disposal=2,optimize=False)
# numerical loop check
h0,n0,c0=get(N,0); h1,n1,c1=get(N,T)
metadata={'tile_world_m':L,'duration_s':T,'frames':F,'fps':F/T,'atlas_grid':[8,8],'frame_px':N,'height_range_m':[-.3,.3],'normal_convention':'RGB encoded tangent normal, X right, Y down in texture, Z up','color_space':{'color':'sRGB','normal':'linear','height':'linear','caustics':'linear'},'loop_max_height_error_m':float(np.max(np.abs(h1-h0))),'loop_max_normal_error':float(np.max(np.abs(n1-n0))),'height_min_max_m':[float(H.min()),float(H.max())], 'modes':allm}
(P/'metadata.json').write_text(json.dumps(metadata,indent=2))
