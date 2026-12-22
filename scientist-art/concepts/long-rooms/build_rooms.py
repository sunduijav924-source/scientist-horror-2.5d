"""Every room at the scale of the first hall, and longer than the screen.
The approved paintings are cut into parts, each part is brought to one common scale (door height
against body height as in hall.png) and set along a longer wall. Nothing is redrawn except the bare
wall, the ceiling and the floor between the parts. Also writes prototype/rooms/long/layout.json, the
map from the old 1860 px coordinates to the new ones, so the game and the art cannot drift apart.
The added stretches are filled by props.py and devices.py: every big object stands in one room, once.
Usage: python3 build_rooms.py [room ...]"""
import json, pathlib, sys
import numpy as np
import props, devices
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, rotate
ROOT = pathlib.Path(__file__).resolve().parents[3]/"prototype"
OUT = ROOT/"rooms/long"
H = 846
A, B = "rooms/rooms-v2.png", "rooms/rooms-02-v2.png"
K = 1860/764.
# picture, source box, height on the old screen, old walking line, scale to the hall
SRC = {
 "stairs": ("ward/stairs.png",None,846,742,.85), "ward": ("ward/room.png",None,846,714,.94),
 "workshop": ("workshop/room.png",None,846,714,.95), "control": ("camera/control-room.png",None,846,720,.93),
 "power": (A,(4,4,924,416),846,792,.83), "holding": (A,(934,4,924,416),846,790,.86),
 "rest": (A,(4,429,924,416),846,764,.78), "escape": (A,(934,429,924,416),846,768,1.),
 "morgue": (B,(2,3,764,328),328*K,774,.64), "pharmacy": (B,(770,3,764,328),328*K,774,.64),
 "office": (B,(2,346,764,316),316*K,752,.63), "canteen": (B,(770,346,764,316),316*K,752,.63),
 "lift": (B,(2,674,764,326),326*K,740,.70), "vent": (B,(770,674,764,326),326*K,740,.90)}
rng = np.random.default_rng(12)

def noise(w, h, long, thin, seed, angle=50):
    n = int(np.hypot(w,h))+80
    a = np.random.default_rng(seed).normal(size=(n if n < 1700 else 1700,n))
    a = rotate(blur(a,(thin,long),mode="wrap"),angle,reshape=False,order=1,mode="wrap")
    a = a[a.shape[0]//2-h//2:][:h,:w]
    return a/a.std()

class Wall:
    """Black room, cold strokes of light on the wall, ragged ceiling and floor."""
    def __init__(self, width, floor, seed, tint=(30,38,60), glow=(), ceiling=210):
        self.w, self.floor = width, floor
        y,x = np.mgrid[0:H,0:width].astype(float)
        self.dry = noise(width,H,44,2.,seed)*.6+noise(width,H,15,1.,seed+1)*.4
        soft = noise(width,H,90,26,seed+2)
        ragged = noise(width,H,30,4.,seed+3)
        level = .47+.28*soft-.0011*np.abs(y-460)
        for gx,gy,r,power in glow: level += power*np.exp(-(((x-gx)+(y-gy)*.8)/r)**2-((y-gy)/300)**2)
        level += -1.4*np.clip((ceiling+34*ragged-y)/90,0,1)
        q = np.clip(level+.16*self.dry,0,1)
        k = np.select([q<.42,q<.62,q<.80],[0.,.45,.8],1.05)
        base = np.array([8,9,14.])
        self.p = base+k[...,None]*(np.array(tint)-base)
        # Floor: a broken lit edge, then dark.
        f = y-floor
        edge = (f>-9+2*ragged)&(f<7+5*ragged)
        self.p[f>-9+2*ragged] = (9,10,15)
        lit = edge&(self.dry>-.5)
        self.p[lit] = np.array(tint)*(1.05+.12*self.dry[lit][:,None])
        streak = (f>12)&(f<46+22*ragged)&(noise(width,H,40,1.6,seed+5,4)>1.0)
        self.p[streak] = np.array(tint)*.55
        self.p *= (1+.05*self.dry+.02*rng.normal(size=(H,width)))[...,None]
        self.seed = seed+20

    def put(self, name, x0, x1, left, flip=False, dim=1., top=30., bottom=846., ragged=(True,True), soft=46., cold=False, roof=None):
        """Old screen columns x0..x1 of a room, left edge at `left` in this one."""
        path,box,tall,line,s = SRC[name]
        im = Image.open(ROOT/path).convert("RGB")
        bx,by,bw,bh = box or (0,0,*im.size)
        bottom = min(bottom,tall)
        ky,kx = bh/tall, bw/1860
        w,h = round((x1-x0)*s), round((bottom-top)*s)
        part = im.resize((w,h),Image.LANCZOS,box=(bx+x0*kx,by+top*ky,bx+x1*kx,min(by+bh,by+bottom*ky)))
        a = np.asarray(part).astype(float)*dim
        if cold: a = a.mean(2,keepdims=True)*np.array([.72,.92,1.42])
        if flip: a = a[:,::-1]
        y0 = round(self.floor+(top-line)*s); left = round(left)
        yy,xx = np.mgrid[0:h,0:w].astype(float)
        self.seed += 7
        r = noise(w,h,26,3.,self.seed)*13
        m = np.ones((h,w))
        if ragged[0]: m = np.minimum(m,(xx+r)/soft-.25)
        if ragged[1]: m = np.minimum(m,(w-1-xx+r)/soft-.25)
        # `roof`: a tight upper edge, for paintings with a window right under the ceiling.
        m = np.minimum(m,(yy+r*1.5)/(soft*1.3)-.3 if roof is None else (yy+r*.25)/roof-.1)
        m = np.minimum(m,(h-1-yy+r*.4)/14.)
        m = np.clip(m*1.6,0,1)[...,None]
        a0,a1 = max(0,left),min(self.w,left+w); b0,b1 = max(0,y0),min(H,y0+h)
        cut = (slice(b0-y0,b1-y0),slice(a0-left,a1-left))
        there = self.p[b0:b1,a0:a1]
        self.p[b0:b1,a0:a1] = there*(1-m[cut])+a[cut]*m[cut]

    def frame(self):
        """The torn blue border every painting has, now only at the ends of the room."""
        y,x = np.mgrid[0:H,0:self.w].astype(float)
        r = noise(self.w,H,30,3.,self.seed+50)*13
        side = np.minimum(x,self.w-1-x)
        out = side+r-26*np.clip((130-y)/130,0,1)-26*np.clip((y-770)/76,0,1)<13
        self.p[out] = np.array([27,34,54])*(1+.08*self.dry[out])[:,None]

    def save(self, name):
        self.frame()
        Image.fromarray(np.clip(self.p,0,255).astype(np.uint8)).save(OUT/f"{name}.webp",quality=93,method=6)

def room(name, width, floor, spans, extra=(), tint=(30,38,60), glow=(), seed=1, after=None, flat=False, roof=None):
    """spans: [old x0, old x1, new left]. Together they are the coordinate map."""
    s = SRC[name][4]
    wall = Wall(width,floor,seed,tint,glow,min(300,floor-(SRC[name][3]-190)*s))
    for e in extra: wall.put(e[0],e[1],e[2],e[3],**(e[4] if len(e)>4 else {}))
    for i,(x0,x1,left) in enumerate(spans): wall.put(name,x0,x1,left,ragged=(left>10 and not flat,left+(x1-x0)*s<width-10 and not flat),soft=1. if flat else 46.,roof=roof)
    if after: after(wall,s)
    wall.save(name)
    table = [[x0,x1,left-x0*s] for x0,x1,left in spans]
    if spans[0][2] > 100: table.insert(0,[0,200,60])  # the painting stands at the far end, he enters at the near one
    return {"width":width,"floor":floor,"line":SRC[name][3],"scale":s,"spans":table}

right_office = 1180
def v3_door(width, dim=.92):
    """The door of the approved stairwell V3."""
    return ("stairs",330,700,width-315,dict(dim=dim))
# Rooms are built in the order they are walked.
def fill(name):
    # props.py: the place itself. devices.py: what the experiment left in it.
    def both(wall, s):
        for part in (props,devices):
            if hasattr(part,name): getattr(part,name)(wall,s)
    return both

PLANS = {
 "stairs": lambda: room("stairs",2560,742,[(0,690,0),(700,1860,1574)],after=fill("stairs"),tint=(24,33,55),seed=11),
 "ward": lambda: room("ward",2532,714,[(0,1291,0),(1291,1860,1997)],
    [("ward",428,1262,1213,dict(flip=True,ragged=(False,False),soft=1.))],flat=True,after=fill("ward"),tint=(33,45,72),seed=31),
 "workshop": lambda: room("workshop",2500,714,[(0,690,0),(690,1860,1388)],after=fill("workshop"),tint=(27,38,63),seed=51),
 "power": lambda: room("power",2690,742,[(0,1370,0),(1370,1860,2053)],[v3_door(2690)],after=fill("power"),tint=(25,33,54),seed=71),
 "holding": lambda: room("holding",2560,742,[(0,1040,0),(1090,1860,1898)],after=fill("holding"),tint=(25,34,54),seed=91),
 "morgue": lambda: room("morgue",2790,742,[(130,1860,1460)],
    [v3_door(2790),("pharmacy",120,1330,150,dict(dim=1.15))],after=fill("morgue"),tint=(24,33,52),seed=111),
 "vent": lambda: room("vent",2660,742,[(0,700,0),(700,1860,1616)],after=fill("vent"),tint=(25,33,53),seed=131),
 "lift": lambda: room("lift",2360,742,[(0,1860,1058)],[("vent",1380,1860,60,dict(top=0))],after=fill("lift"),tint=(25,32,52),seed=151),
 "rest": lambda: room("rest",2460,742,[(0,1100,0),(1100,1860,1867)],after=fill("rest"),tint=(25,33,54),seed=171),
 "canteen": lambda: room("canteen",2690,742,[(0,1860,0)],[v3_door(2690)],
    tint=(24,34,55),roof=12.,after=fill("canteen"),seed=191),
 "office": lambda: room("office",2640,742,[(0,430,0),(430,1860,right_office)],[v3_door(2640)],after=fill("office"),tint=(24,33,54),seed=211),
 "control": lambda: room("control",2480,720,[(0,1270,0),(1270,1860,1931)],after=fill("control"),tint=(25,33,54),seed=231),
 "escape": lambda: room("escape",2500,768,[(0,1860,640)],after=fill("escape"),tint=(25,32,52),seed=251)}

def make(name): return name,PLANS[name]()
if __name__ == "__main__":
    from multiprocessing import Pool
    OUT.mkdir(parents=True,exist_ok=True)
    path = OUT/"layout.json"
    table = json.loads(path.read_text()) if path.exists() else {}
    with Pool(4) as pool: table.update(dict(pool.map(make,sys.argv[1:] or list(PLANS),chunksize=1)))
    path.write_text(json.dumps(table,indent=1))
