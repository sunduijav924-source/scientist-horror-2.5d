"""The hand of lab-stairwell-v3, for code (Claude, 2026-12-24): flat planes of blue, few and large
black shadows, and edges that fray along the stroke because every hair of the brush stops elsewhere.
Import this before painting and it replaces the wall and the way objects are laid on it."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as blur, map_coordinates
import build_rooms as rooms, props
H = rooms.H; BLACK = np.array([6.,7.,10.])

def hairs(h, w, angle, seed, thick=1.5, length=70):
    """One number for each hair: it hardly changes along the stroke and jumps across it."""
    r = np.random.default_rng(seed); t = np.deg2rad(angle); y,x = np.mgrid[0:h,0:w].astype(float)
    u,v = x*np.cos(t)-y*np.sin(t),x*np.sin(t)+y*np.cos(t); u -= u.min(); v -= v.min(); out = 0
    for k,(a,g) in enumerate(((thick,.55),(thick*3.2,.75),(thick*11,.6))):
        n = r.normal(size=(int(v.max()/a)+4,int(u.max()/length)+4)); out = out+g*map_coordinates(n,[v/a,u/length],order=1)
    return out/out.std()

def fray(a, angle, reach, seed, thick=1.5):
    """Drag a picture along the stroke, every hair by its own amount."""
    h,w = a.shape[:2]; n = hairs(h,w,angle,seed,thick); t = np.deg2rad(angle); y,x = np.mgrid[0:h,0:w].astype(float)
    c = [y+n*reach*np.sin(t),x-n*reach*np.cos(t)]
    return map_coordinates(a,c,order=1) if a.ndim == 2 else np.stack([map_coordinates(a[...,i],c,order=1) for i in range(a.shape[2])],-1)

def shape(w, h, polys):
    im = Image.new("L",(w,h),0); d = ImageDraw.Draw(im)
    for q in polys: d.polygon([tuple(p) for p in q],fill=255)
    return np.asarray(im)/255.

def dry(m, angle, seed, gap=.16):
    """Paint runs out toward the end of a stroke and the hairs show."""
    n = hairs(*m.shape,angle,seed,1.2,120); s = blur(m,7)
    return np.clip(m*np.clip((s-gap*(n+1.15))*7,0,1),0,1)

class Wall(rooms.Wall):
    def __init__(self, width, floor, seed, tint=(30,38,60), glow=(), ceiling=210):
        self.w,self.floor,self.seed = width,floor,seed+20; r = np.random.default_rng(seed); y,x = np.mgrid[0:H,0:width].astype(float)
        self.dry = rooms.noise(width,H,44,2.,seed)*.6+rooms.noise(width,H,15,1.,seed+1)*.4; soft = rooms.noise(width,H,150,60,seed+2)
        tint = np.array(tint,float); plane = tint*(.84+.10*soft+.045*self.dry)[...,None]
        for gx,gy,rad,power in glow: plane *= (1+.75*power*np.exp(-((x-gx)/rad)**2-((y-gy)/260)**2))[...,None]
        # A few flat patches of light, all laid down at one angle.
        lit = [[(a,b),(a+L*.62,b-L*.56),(a+L*.62+T,b-L*.50),(a+T,b+L*.10)] for a,b,L,T in ((r.uniform(200,width-500),r.uniform(430,640),r.uniform(90,230),r.uniform(50,110)) for _ in range(max(4,width//420)))]
        m = dry(fray(shape(width,H,lit),42,13,seed+3),42,seed+4)[...,None]*.75; plane = plane*(1-m)+tint*np.array([1.36,1.36,1.28])*m
        # The dark comes down from the ceiling in a few heavy strokes.
        xs = np.linspace(-80,width+80,max(9,width//230)); ys = ceiling+r.uniform(-85,135,len(xs)); roof = [(-90,-9)]+list(zip(xs,ys))+[(width+90,-9)]
        slabs = []; k = r.uniform(120,360)
        while k < width-150: # tall shadows leaning like the light does
            t = r.uniform(70,210); lean = r.uniform(120,300); top = ceiling-60; slabs.append([(k+lean,top),(k+lean+t,top),(k+t*.8,floor+8),(k-t*.1,floor+8)]); k += r.uniform(430,760)
        d1 = dry(fray(shape(width,H,[roof]),24,40,seed+5,1.7),24,seed+6,.10); d2 = dry(fray(shape(width,H,slabs),56,30,seed+7,1.7),56,seed+8,.13)
        light = np.zeros((H,width))
        for gx,gy,rad,power in glow: light = np.maximum(light,min(1.,power*2.4)*np.exp(-((x-gx)/(rad*.8))**2-((y-gy)/230)**2))
        for m,p in ((d1,.98),(d2*(1-.8*light),.90)): plane = plane*(1-p*m[...,None])+BLACK*p*m[...,None]
        # Floor: one lit stroke, one half dry under it, then nothing.
        plane[y > floor-2] = BLACK
        a = shape(width,H,[[(-60,floor-9),(width+60,floor-9),(width+60,floor+15),(-60,floor+15)]]); b = shape(width,H,[[(s,floor+27),(s+r.uniform(200,620),floor+25),(s+r.uniform(200,560),floor+36),(s+20,floor+37)] for s in r.uniform(0,width,width//330)])
        for q,g,s in ((a,1.12,seed+9),(b,.5,seed+10)):
            m = dry(fray(q,2,26,s,1.3),2,s+30,.13)[...,None]; plane = plane*(1-m)+tint*g*(1+.10*self.dry[...,None])*m
        self.p = plane*(1+.012*r.normal(size=(H,width)))[...,None]

def wobble(a, seed, much):
    h,w = a.shape[:2]; r = np.random.default_rng(seed); y,x = np.mgrid[0:h,0:w].astype(float); c = []
    for g in (y,x):
        n = blur(r.normal(size=(h,w)),16); f = blur(r.normal(size=(h,w)),4); c.append(g+(n/n.std()*.8+f/f.std()*.35)*much)
    return np.stack([map_coordinates(a[...,i],c,order=1) for i in range(a.shape[2])],-1)

def put(self, wall, dim=1., torn=1.5, fade=1., tone=(1,1,1), shade=1.):
    """`shade` low: a thing that must be read (glass, numbers). High: iron in the dark."""
    a = np.asarray(self.im.resize((self.w,self.h),Image.BOX)).astype(float); a[...,:3] *= np.array(tone)*a[...,3:]/255.
    read = shade < .3; a = wobble(a,self.seed*3+5,.9 if read else 1.7)
    m = a[...,3]/255.; rgb = a[...,:3]/np.maximum(m,.02)[...,None]
    # An edge is one pull of the brush: the hairs run along it and some of them miss.
    s = blur(m,2.2); gy,gx = np.gradient(blur(m,3.)); up = blur(np.abs(gx),6); flat = blur(np.abs(gy),6); k = np.clip((up-flat)/(up+flat+1e-4)*2+.5,0,1)
    n = hairs(self.h,self.w,88,self.seed+71,1.4,90)*k+hairs(self.h,self.w,3,self.seed+72,1.4,90)*(1-k)
    s = np.maximum(s,m*.60)  # a thin line is a stroke of its own
    m = np.where(m > .02,np.clip((s+(.05 if read else .13)*n-.40)*4.5,0,1),0.)
    # Iron stands black against the blue wall. Only what is lit or coloured keeps its paint.
    lum = rgb.max(2); warm = np.clip((rgb[...,0]-rgb[...,2]-8)/25,0,1); keep = np.clip(np.maximum(warm,(lum-70)/28),0,1); body = 1-(.16 if read else .50)*(1-keep); rgb *= body[...,None]
    # Two or three large shadows with a hard, hairy edge. Nothing is modelled inside them.
    y,x = np.mgrid[0:self.h,0:self.w].astype(float); L = max(60,min(self.w,self.h)*.55); r = np.random.default_rng(self.seed+9)
    q = blur(r.normal(size=(self.h+40,self.w+40)),(L*.32,L*.22))[20:-20,20:-20]; q = q/(q.std()+1e-6)*.62+.75*(y/self.h-.5)+.45*(x/self.w-.5)
    q = fray(q,52,20 if self.w*self.h > 60000 else 7,self.seed+31,1.6); dark = np.clip((q-(1.30-1.45*shade))*7,0,1)*np.clip(.25+shade*1.15,0,.93)
    dark *= 1-.72*blur(keep,1.5)  # what has to be read stays out of the shadow
    rgb = rgb*(1-dark[...,None])+BLACK*dark[...,None]
    # Bright lines are laid with an almost dry brush. A pale face or a word is not a line.
    thin = np.clip((lum-blur(lum,5)-22)/30,0,1)*(1-warm)
    rgb *= (1-np.clip((lum-88)/80,0,1)*thin*np.clip(n-.45,0,.6)*(not read))[...,None]
    y0,x0 = self.y0,self.x0; cut = wall.p[y0:y0+self.h,x0:x0+self.w]; g = wall.dry[y0:y0+self.h,x0:x0+self.w,None]; k = (m*fade)[...,None]
    cut[:] = cut*(1-k)+rgb*dim*k*(1+.05*g)

props.Prop.put = put
