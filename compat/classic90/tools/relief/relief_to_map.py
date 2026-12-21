# Гива по настоящему рельефу: высоты Copernicus DEM 30 м (ESA, свободная лицензия)
# -> карта игры 140x140 клеток по 10 м (terrain.png, height.png, objects.json).
# Запуск: python3 tools/relief/relief_to_map.py  (нужны numpy, scipy, pillow, tifffile)
# Файлы появляются в out/ рядом с запуском; копировать в missions/giva_relief/.
import os, urllib.request
os.makedirs('dem',exist_ok=True); os.makedirs('out',exist_ok=True)
URL='https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N31_00_E035_00_DEM/Copernicus_DSM_COG_10_N31_00_E035_00_DEM.tif'
if not os.path.exists('dem/cop.tif'): urllib.request.urlretrieve(URL,'dem/cop.tif')
import tifffile, numpy as np
from scipy import ndimage as nd
from PIL import Image
a=tifffile.imread('dem/cop.tif').astype(np.float64)
lat0,lon0=31.8236,35.2319
N=140; CELL=10.0
mlat=111320.0; mlon=111320.0*np.cos(np.radians(lat0))
# median 3x3 to remove buildings
r0=int((32-lat0)*3600)-60; c0=int((lon0-35)*3600)-60
sub=nd.median_filter(a[r0:r0+121,c0:c0+121],size=3)
ys,xs=np.mgrid[0:N,0:N]
dx=(xs-N/2+0.5)*CELL; dy=(ys-N/2+0.5)*CELL  # y south
lat=lat0-dy/mlat; lon=lon0+dx/mlon
rr=(32-lat)*3600-r0-0.5; cc=(lon-35)*3600-c0-0.5
h=nd.map_coordinates(sub,[rr,cc],order=3)
h=nd.gaussian_filter(h,2.0)
np.save('out/h.npy',h)
print(h.min(),h.max())
for row in h[::7,::7]: print(' '.join('%3d'%(v-700) for v in row))
im=((h-h.min())/(h.max()-h.min())*255).astype(np.uint8)
Image.fromarray(im).resize((560,560),Image.NEAREST).save('out/h.png')

# ---------- карта ----------
import numpy as np, json, heapq
from scipy import ndimage as nd
from PIL import Image
rng=np.random.default_rng(1020)
N=h.shape[0]
TH=[752,772,792,812]
L=np.digitize(h,TH).astype(np.int32)
# clean tiny islands of a level (mode filter)
for _ in range(2):
    m=nd.generic_filter(L,lambda v: np.bincount(v.astype(int)).argmax(),size=5,mode='nearest').astype(np.int32)
    L=m
# limit neighbour jumps to 1
for _ in range(10):
    changed=False
    for dy,dx in [(0,1),(1,0)]:
        a=L[:N-dy,:N-dx]; b=L[dy:,dx:]
        mask=(a-b)>1
        if mask.any(): b[mask]=a[mask]-1; changed=True
        mask=(b-a)>1
        if mask.any(): a[mask]=b[mask]-1; changed=True
    if not changed: break
gy,gx=np.gradient(h,CELL); slope=np.hypot(gx,gy)  # m/m
# D8 flow accumulation
order=np.argsort(-h,axis=None); acc=np.ones(N*N)
hf=h.ravel()
dirs=[(-1,-1),(-1,0),(-1,1),(0,-1),(0,1),(1,-1),(1,0),(1,1)]
down=np.full(N*N,-1)
for i in range(N*N):
    y,x=divmod(i,N); best=0; bj=-1
    for dy,dx in dirs:
        yy,xx=y+dy,x+dx
        if 0<=yy<N and 0<=xx<N:
            d=(hf[i]-hf[yy*N+xx])/np.hypot(dy,dx)
            if d>best: best=d; bj=yy*N+xx
    down[i]=bj
for i in order:
    if down[i]>=0: acc[down[i]]+=acc[i]
acc=acc.reshape(N,N)
np.save('out/acc.npy',acc)
noise=nd.gaussian_filter(rng.standard_normal((N,N)),4); noise/=noise.std()
noise2=nd.gaussian_filter(rng.standard_normal((N,N)),1.5); noise2/=noise2.std()
PLAIN,FERTILE,PASTURE,ROCK,FOREST,SCRUB,SAND,WATER,WADI,SPRING,SEA=range(11)
T=np.full((N,N),PASTURE)
cy,cx=np.unravel_index(h.argmax(),h.shape)
yy,xx=np.mgrid[0:N,0:N]; dist=np.hypot(yy-cy,xx-cx)
T[slope<0.07]=PLAIN
T[(slope>0.15)&(noise2>-0.6)]=SCRUB
T[(slope>0.21)&(noise2>-0.2)]=ROCK
T[(dist<22)&(slope>0.17)]=ROCK   # limestone steps of the tell
lacc=nd.gaussian_filter(np.log(acc),2.5)
valley=(lacc>2.9)&(slope<0.13)&(L<=2)
T[valley]=FERTILE
T[(L<=1)&(slope<0.09)]=FERTILE
forest=(dist>35)&(slope>0.09)&(gy>-0.02)&(noise>0.5)
T[forest]=FOREST
T[(L==4)&(slope<0.12)]=PLAIN
# wadis: 4-connected lines along big flow paths
W=np.zeros((N,N),bool)
src=np.argwhere(acc>650)
for y,x in src:
    W[y,x]=True
    j=down[y*N+x]
    if j>=0:
        y2,x2=divmod(j,N)
        if y2!=y and x2!=x: W[y,x2]=True
T[W]=WADI
T[nd.binary_dilation(W,iterations=2)&(T!=WADI)&(slope<0.16)&(T!=ROCK)]=FERTILE
# remove single specks
for t in [ROCK,FOREST,SCRUB]:
    m=T==t; lab,n=nd.label(m)
    sizes=nd.sum(m,lab,range(1,n+1))
    for k,s in enumerate(sizes):
        if s<6: T[lab==k+1]=PASTURE
np.save('out/T.npy',T); np.save('out/L.npy',L)
print('summit',cy,cx,'counts',np.bincount(T.ravel(),minlength=11),'levels',np.bincount(L.ravel()))
pal={PLAIN:0xC8B878,FERTILE:0x58B030,PASTURE:0xA8D070,ROCK:0x808080,FOREST:0x1E5A1E,SCRUB:0x808030,SAND:0xF0E0A0,WATER:0x40A0E0,WADI:0x7A4A20,SPRING:0xE02020,SEA:0x103C80}
img=np.zeros((N,N,3),np.uint8)
for t,v in pal.items(): img[T==t]=[(v>>16)&255,(v>>8)&255,v&255]
shade=(0.75+0.25*(L/4.0))[...,None]
Image.fromarray((img*shade).astype(np.uint8)).resize((560,560),Image.NEAREST).save('out/T.png')

# ---------- roads ----------
cost=1+40*slope+0.6*np.clip(noise2+1,0,None)
cost[T==SCRUB]+=3; cost[T==FOREST]+=8; cost[T==ROCK]+=25; cost[T==WADI]+=2
def path(starts, goal_fn, bias=None):
    c=cost if bias is None else cost+bias
    dist_=np.full((N,N),np.inf); prev={}
    pq=[]
    for s_ in starts: dist_[s_]=0; heapq.heappush(pq,(0,s_))
    while pq:
        d,(y,x)=heapq.heappop(pq)
        if d>dist_[y,x]: continue
        if goal_fn(y,x):
            p=[(y,x)]
            while p[-1] in prev: p.append(prev[p[-1]])
            p=p[::-1]; out=[p[0]]
            for a_,b_ in zip(p,p[1:]):
                if a_[0]!=b_[0] and a_[1]!=b_[1]:
                    cand=[(b_[0],a_[1]),(a_[0],b_[1])]
                    cand=[q for q in cand if abs(L[q]-L[a_])<=1 and abs(L[q]-L[b_])<=1]
                    out.append(min(cand,key=lambda q: c[q]))
                out.append(b_)
            return out
        for dy,dx in dirs:
            y2,x2=y+dy,x+dx
            if not (0<=y2<N and 0<=x2<N and abs(L[y2,x2]-L[y,x])<=1): continue
            if dy and dx:
                ok=[(y+dy,x),(y,x+dx)]
                ok=[q for q in ok if abs(L[q]-L[y,x])<=1 and abs(L[q]-L[y2,x2])<=1]
                if not ok: continue
            if True:
                nd_=d+c[y2,x2]*(1.414 if dy and dx else 1)+(3 if L[y2,x2]!=L[y,x] else 0)
                if nd_<dist_[y2,x2]: dist_[y2,x2]=nd_; prev[(y2,x2)]=(y,x); heapq.heappush(pq,(nd_,(y2,x2)))
# main road: keep it west of the tell (ancient road ran along its western foot)
west_bias=np.clip((xx-(cx-14))*0.6,0,None)*(np.abs(yy-cy)<35)
main=path([(N-1,x) for x in range(20,cx)], lambda y,x: y==0 and x<cx+20, west_bias)
roads=set(main)
mset=[p for p in main if abs(p[0]-cy)<30]
# east branch toward Geba and Michmash (north-east)
east=path(mset, lambda y,x: x==N-1 and y<cy-10)
roads|=set(east)
# track up to the summit
top=path(mset, lambda y,x: L[y,x]==4 and dist[y,x]<4)
roads|=set(top)
for y,x in roads:
    if T[y,x] in (SCRUB,FOREST,ROCK): T[y,x]=PLAIN
np.save('out/T.npy',T)
entry=[int(main[0][1]),int(main[0][0])]; exit_=[int(main[-1][1]),int(main[-1][0])]
obj={"buildings":[],"entry":entry,"exit":exit_,"format":1,"name":"giva",
     "roads":[[int(x),int(y)] for y,x in sorted(roads)]}
json.dump(obj,open('out/objects.json','w'),indent='\t',ensure_ascii=False)
img=np.zeros((N,N,3),np.uint8)
for t,v in pal.items(): img[T==t]=[(v>>16)&255,(v>>8)&255,v&255]
Image.fromarray(img).save('out/terrain.png')
g=np.array([0,64,128,191,255],np.uint8)[L]
Image.fromarray(np.stack([g]*3,-1)).save('out/height.png')
prev_=(img*(0.7+0.3*(L/4.0))[...,None]).astype(np.uint8)
for y,x in roads: prev_[y,x]=[20,20,20]
Image.fromarray(prev_).resize((560,560),Image.NEAREST).save('out/T.png')
print('roads',len(roads),'entry',entry,'exit',exit_)
