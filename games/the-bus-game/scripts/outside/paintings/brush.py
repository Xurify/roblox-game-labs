# gouache: strokes that follow the shapes (Kuwahara along the grain), flat patches of colour, paper, a rough painted edge
import sys,glob,os,numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import uniform_filter,gaussian_filter,map_coordinates
d=os.path.dirname(os.path.abspath(sys.argv[0])); ids=sys.argv[1].split(',')
def kuwahara(a,r):
    h,w,_=a.shape; best=None
    lum=a@np.array([.3,.59,.11])
    m=np.stack([uniform_filter(a[...,i],r+1,mode='reflect') for i in range(3)],-1); v=uniform_filter(lum**2,r+1,mode='reflect')-uniform_filter(lum,r+1,mode='reflect')**2
    o=r//2; out=np.zeros_like(a); wt=np.zeros((h,w,1))
    for dy,dx in((-o,-o),(-o,o),(o,-o),(o,o),(0,-o),(0,o),(-o,0),(o,0)):
        mm=np.roll(m,(dy,dx),(0,1)); vv=np.roll(v,(dy,dx),(0,1))
        k=(1/(1+(np.maximum(vv,0)*4000)))[...,None]**4+1e-9; out+=mm*k; wt+=k
    return out/wt
def noise(n,s,seed):
    r=np.random.default_rng(seed).standard_normal((n,n)); q=gaussian_filter(r,s,mode='wrap'); return q/q.std()
def paint(id):
    if id=='ways':
        # one card with the four ways on it
        W=Image.new('RGB',(1024,1024),(249,238,215))
        for i,k in enumerate(('sky','wheels','boat','dive')): W.paste(Image.open(f'{d}/p-{k}.png').crop((26,26,486,486)).resize((478,478),Image.LANCZOS),(26+(i%2)*494,26+(i//2)*494))
        W.resize((512,512),Image.LANCZOS).save(f'{d}/p-{id}.png'); return
    a=np.asarray(Image.open(f'{d}/raw-{id}.png').convert('RGB')).astype(float)/255; n=a.shape[0]; seed=sum(map(ord,id))
    a=kuwahara(a,8); 
    # the hand is never quite straight
    yy,xx=np.mgrid[0:n,0:n].astype(float); wx,wy=noise(n,14,seed)*1.2,noise(n,14,seed+1)*1.2
    a=np.stack([map_coordinates(a[...,i],[yy+wy,xx+wx],order=1,mode='reflect') for i in range(3)],-1)
    a=kuwahara(a,5)
    # strokes: noise pulled along the edges of the shapes
    l=gaussian_filter(a@np.array([.3,.59,.11]),4); gy,gx=np.gradient(l); jx,jy,jz=(gaussian_filter(q,16) for q in(gx*gx,gy*gy,gx*gy))
    t=.5*np.arctan2(2*jz,jx-jy)+np.pi/2; f=np.random.default_rng(seed).standard_normal((n,n)); f=gaussian_filter(f,1.6); s=np.zeros((n,n))
    for k in range(-14,15,2): s+=map_coordinates(f,[yy+np.sin(t)*k,xx+np.cos(t)*k],order=1,mode='wrap')
    s/=s.std()
    a=np.clip(a*(1+s[...,None]*.022)+noise(n,40,seed+2)[...,None]*.012,0,1)
    m=a.mean(-1,keepdims=True); a=np.clip(m+(a-m)*1.0,0,1); a=np.clip(.5+(a-.5)*1.05+.015,0,1)
    # paper shows at the edge, where the brush stopped
    e=np.minimum(np.minimum(xx,n-1-xx),np.minimum(yy,n-1-yy)); e=e+noise(n,34,seed+3)*4+noise(n,3,seed+4)*1.1
    k=np.clip((e-40)/7,0,1)[...,None]; paper=np.array([.976,.933,.843])*(1+noise(n,1.2,5)[...,None]*.012)
    a=paper*(1-k)+a*k*(1+noise(n,1.2,5)[...,None]*.012)
    Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).resize((512,512),Image.LANCZOS).save(f'{d}/p-{id}.png')
for i in ids:
    try: paint(i)
    except Exception as x: print(i,x)
