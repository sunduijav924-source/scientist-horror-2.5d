"""Close-up faces and a reaching hand for the caught screen, in the ink style of ward-ab-v2.
A form is modelled as a height map, lit from one side and cut into a few flat tones with slanted strokes.
Writes prototype/ward/scare/*.png. Usage: python3 build_scare.py"""
import pathlib
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as blur, rotate, map_coordinates
OUT = pathlib.Path(__file__).resolve().parents[3]/"prototype/ward/scare"
W, H = 1000, 1240
rng = np.random.default_rng(9)
Y, X = np.mgrid[0:H, 0:W].astype(float)
X = (X-W/2)/360.; Y = (Y-H*.46)/360.
TONES = [(7,8,13),(18,20,30),(38,39,52),(70,70,84),(112,112,126),(168,172,186)]

def strokes(long, thin, angle=-52, seed=0):
    """Noise drawn out along one slanted direction, like a dry brush."""
    n = 1800
    a = np.random.default_rng(seed).normal(size=(n,n))
    a = rotate(blur(a,(thin,long)),angle,reshape=False,order=1)
    a = a[n//2-H//2:n//2+H//2, n//2-W//2:n//2+W//2]
    return a/a.std()
DRY = strokes(46,2.2,seed=1)*.6+strokes(16,1.1,seed=2)*.4
WOB = blur(rng.normal(size=(H,W)),5); WOB /= WOB.std()
WOBX = blur(rng.normal(size=(H,W)),9); WOBX /= WOBX.std()

def bump(x,y,rx,ry,p=1.):
    return np.exp(-(((X-x)/rx)**2+((Y-y)/ry)**2)**p)
def both(x,y,rx,ry,p=1.): return bump(x,y,rx,ry,p)+bump(-x,y,rx,ry,p)
def line(points, width, x=None, y=None):
    """Soft mark along a polyline that thins out at both ends."""
    x = X if x is None else x; y = Y if y is None else y
    d = np.full(x.shape,9.)
    n = len(points)-1
    for i in range(n):
        (ax,ay),(bx,by) = points[i],points[i+1]
        dx,dy = bx-ax,by-ay
        t = np.clip(((x-ax)*dx+(y-ay)*dy)/(dx*dx+dy*dy),0,1)
        u = (i+t)/n
        d = np.minimum(d,np.hypot(x-ax-t*dx,y-ay-t*dy)/(width*(.25+np.sin(np.pi*np.clip(u,.02,.98)))))
    return np.exp(-d*d)
def tone_image(v, alpha, extra=None):
    q = np.clip(v+DRY*.055,0,.999)
    edges = [0,.10,.24,.42,.62,.83]
    rgb = np.zeros((H,W,3))
    for e,c in zip(edges,TONES): rgb[q>=e] = c
    if extra is not None:
        for mask,color in extra: rgb = rgb*(1-mask[...,None])+np.array(color)*mask[...,None]
    rgb *= (1+.05*DRY+.03*rng.normal(size=(H,W)))[...,None]
    return Image.fromarray(np.dstack([np.clip(rgb,0,255),np.clip(alpha,0,1)*255]).astype(np.uint8),"RGBA")
def light(h, side=(-.62,-.42,.66)):
    gy,gx = np.gradient(blur(h,2.2)*360.)
    n = np.dstack([-gx,-gy,np.ones_like(h)]); n /= np.linalg.norm(n,axis=2)[...,None]
    s = np.array(side)/np.linalg.norm(side)
    rim = np.clip(n@(np.array([.93,-.1,.2])/.957),0,1)**3
    return np.clip(n@s,0,1)*.78+rim*.17
def rough(d, w=.012): return np.clip((-d-WOB*.013-DRY*.007)/w+.5,0,1)

def face(kind, open_):
    o = float(open_)
    chin = 1.10+.52*o
    mouth = .66+.21*o
    skull = lambda y: np.where(y<0,.80*np.sqrt(np.clip(1-(y/1.08)**2,0,1)),
        .80-.22*np.clip(y/.5,0,1)**1.3-.27*np.clip((y-.35)/(chin-.35),0,1)**1.6)
    half = skull(Y)*np.sqrt(np.clip(1-np.clip((Y-chin+.28)/.28,0,1)**2,0,1))
    d = np.abs(X)-np.maximum(half,.001)
    d = np.where(half<=.002,.3,d)
    r = np.clip(np.abs(X)/np.maximum(half,.01),0,1)
    h = .62*np.sqrt(np.clip(1-r**2.4,0,1))
    crook = .035 if kind=="a" else -.05
    h += .16*both(.36,-.33,.34,.10)+.10*bump(0,-.62,.5,.35)              # brow, forehead
    h -= .40*both(.33,-.06,.225,.17,1.4)                                     # sockets
    h += .22*both(.50,.22,.17,.12)-.30*both(.43,.60+.1*o,.16,.28)           # cheekbones, hollows
    nose = np.exp(-((X-crook*(Y+.2))/(.075+.055*np.clip((Y+.1)/.4,0,1)))**2)
    h += .30*nose*np.clip((Y+.28)/.5,0,1)*(1/(1+np.exp((Y-.33)/.018)))
    h += .10*both(.115,.29,.06,.055)
    h += .10*bump(0,chin-.14,.20,.10)
    for i,(y,b) in enumerate([(-.55,.03),(-.68,-.02),(-.80,.02)]):
        h -= .022*line([(-.45,y+.05),(-.15,y+b),(.15,y-b),(.47,y+.04)],.016)
    for s in (-1,1):
        h -= .07*line([(s*.15,.25),(s*.31,.42),(s*(.34+.02*o),mouth+.02),(s*.27,chin-.22)],.026)
        h -= .045*line([(s*.13,.10),(s*.33,.20),(s*.52,.10)],.02)
        h -= .035*line([(s*.18,.02),(s*.12,-.30),(s*.07,-.50)],.02)
        if o:
            h -= .04*line([(s*.44,.32),(s*.50,.70),(s*.36,1.18)],.02)
            h -= .03*line([(s*.56,.30),(s*.58,.62),(s*.46,1.0)],.018)
    v = light(h)
    v *= 1-.93*both(.33,-.055,.20,.145,1.8)
    v *= 1-.35*both(.33,.0,.30,.24)
    v *= 1-.8*both(.062,.345,.036,.024,1.5)
    v *= 1-.55*np.clip((Y-chin+.15)/.2,0,1)
    v *= 1-.42*np.clip((X-.1)/.7,0,1)
    extra = []
    # Mouth: a tall crooked hole, or a line that is slightly too wide.
    mx,my = X-crook*.6, Y-mouth
    if o:
        my = my-.05*mx
        mw = .245*np.sqrt(np.clip(1-(np.abs(my)/.47)**2.3,0,1))*(1-.16*my)
        md = np.where(mw>0.004,np.abs(mx)-mw,.2)
        lip = rough(md-.045,.03); hole = rough(md)
        v = v*(1-.62*lip)
        v = np.where(hole>.5,.03,v)
        v = np.maximum(v,(hole>.5)*.17*np.exp(-((mx/.13)**2+((my-.33)/.10)**2)**1.5))  # tongue
        teeth = np.zeros((H,W)); shade = np.zeros((H,W))
        for top in (1,0):
            for j in range(-3,4):
                if (top,j) in ((1,2),(0,-1)): continue
                w0 = .064-.004*abs(j)
                cx = j*.064+rng.uniform(-.006,.006)
                edge = .47*(1-(min(abs(cx)/.245,.93))**2)**.42
                ln = (.21 if top else .17)*(1-.09*abs(j))*rng.uniform(.8,1.25)
                t = (my+edge+.0)/ln if top else (edge+.0-my)/ln
                td = np.abs(mx-cx-rng.uniform(-.012,.012)*t)-w0*.50*(1-.45*np.clip(t,0,1)**2)
                m = np.clip(-np.maximum(td,np.maximum(t-1,-t)*ln)/.008+.5,0,1)
                teeth = np.maximum(teeth,m*hole); shade = np.where(m>.5,.34+.42*np.clip(t,0,1)-.13*(mx>.05)-.05*abs(j)/2,shade)
        v = np.where(teeth>.5,shade,v)
        for sx in (-.10,.07,.12):   # spit
            m = line([(sx,mouth-.36),(sx*.92,mouth),(sx*.8,mouth+.36)],.0045)
            v = np.maximum(v,m*hole*.45)
    else:
        v *= 1-.93*line([(-.30,mouth+.075),(-.17,mouth+.012),(.0,mouth-.012),(.15,mouth+.004),(.27,mouth+.085)],.024)
        v *= 1-.3*bump(0,mouth+.075,.2,.035)
    # Eyes. A stares out of black holes. B has none left to see with.
    for s in (-1,1):
        ex,ey = s*.33,-.045+(.012 if s>0 else 0)
        if kind=="a":
            rr = np.hypot(X-ex,(Y-ey)*(1.0 if o else 1.25))
            ball = rough(rr-(.112 if o else .088))
            v = np.where(ball>.5,.93-.50*np.clip(rr/.112,0,1)**4-.22*(Y<ey-.05),v)
            iris = np.clip(((.021 if o else .028)-np.hypot(X-ex+.004,Y-ey-.004)-WOB*.002)/.006+.5,0,1)
            v = np.where(iris>.5,.02,v)
            for k in range(6):
                a = k*1.05+s
                v -= .22*line([(ex+.11*np.cos(a),ey+.11*np.sin(a)),(ex+.075*np.cos(a+.25),ey+.075*np.sin(a+.25))],.005)*ball
        else:
            lid = np.abs(Y-ey-.03*np.cos((X-ex)*9))-.066*np.sqrt(np.clip(1-((X-ex)/.135)**2,0,1))
            ball = rough(np.where(np.abs(X-ex)<.135,lid,.2))
            v = np.where(ball>.5,.86-.30*np.abs(X-ex)/.13-.25*(Y<ey-.025),v)
            v -= .10*ball*bump(ex,ey+.01,.045,.045,2)
    alpha = rough(d)
    # Neck, lost in the dark below.
    neck = rough(np.abs(X)-.36-.10*np.clip(Y-1.0,0,2))*(Y>.55)*np.clip((1.95-Y)/.4,0,1)
    tendon = .15*np.clip(.6+np.sin(X*26+1.),0,1)*(X<.15)
    v = np.where(alpha>.5,v,tendon*(Y>.6)); alpha = np.maximum(alpha,neck)
    # Ears
    if kind=="a":
        for s in (-1,1):
            e = rough(np.hypot((X-s*.83)/.10,(Y-.08)/.20)-1,.1)*(alpha<.5)
            v = np.where(e>.5,.30-.1*(s>0)-.22*bump(s*.83,.08,.045,.11,2),v); alpha = np.maximum(alpha,e)
    # Hair
    def lock(p, w, t):
        nonlocal v, alpha
        q = np.array(p); x0,y0 = q.min(0)-.05; x1,y1 = q.max(0)+.05
        c = (slice(max(0,int(y0*360+H*.46)),max(0,int(y1*360+H*.46))),slice(max(0,int(x0*360+W/2)),max(0,int(x1*360+W/2))))
        if not X[c].size: return
        m = np.clip((line(p,w,X[c],Y[c])-.42)/.12,0,1)
        v[c] = np.where(m>.5,t+.05*(DRY[c]>1.1),v[c]); alpha[c] = np.maximum(alpha[c],m)
    r2 = np.random.default_rng(4)
    if kind=="a":
        cap = rough(np.maximum(np.hypot(X/.84,(Y+.16)/.98)-1,Y+.70+.10*np.sin(X*17)-.16*np.abs(X)+.03*DRY),.03)
        v = np.where(cap>.5,.05+.09*(DRY>1.2),v); alpha = np.maximum(alpha,cap)
        for i in range(70):
            a = r2.uniform(-1.15,1.15); x0,y0 = .80*np.sin(a),-.16-.95*np.cos(a)
            ln = r2.uniform(.08,.24); b = a+r2.uniform(-.7,.7)
            lock([(x0*.86,y0*.86),(x0,y0),(x0+ln*np.sin(b),y0-ln*np.cos(b))],.016,.05)
    else:
        cap = rough(np.maximum(np.hypot(X/.90,(Y+.12)/1.06)-1,Y+.50-.5*np.abs(X-.1)+.03*DRY),.03)
        v = np.where(cap>.5,.05+.09*(DRY>1.2),v); alpha = np.maximum(alpha,cap)
        for i in range(120):
            x0 = r2.uniform(-.86,.86)
            if abs(x0)<.50 and r2.random()<.38: continue
            bow = np.sign(x0)*r2.uniform(.02,.22); ln = r2.uniform(.7,1.75)*(1 if abs(x0)>.45 else .62)
            y0 = -1.12*np.sqrt(max(.05,1-(x0/.92)**2))+.1
            lock([(x0*.45,y0-.02),(x0*.95,y0+.25),(x0+bow,y0+ln*.6),(x0+bow*.5+r2.uniform(-.1,.1),y0+ln)],r2.uniform(.010,.026),.04 if i%5 else .15)
    return tone_image(v,alpha)

def hand():
    """Left hand, palm towards us, fingers spread and far too long."""
    h = np.full((H,W),-1.); part = np.zeros((H,W))
    def bone(ax,ay,bx,by,ra,rb,z=0.):
        nonlocal h
        dx,dy = bx-ax,by-ay
        t = np.clip(((X-ax)*dx+(Y-ay)*dy)/(dx*dx+dy*dy),0,1)
        r = ra+(rb-ra)*t+WOBX*.004
        q = r*r-(X-ax-t*dx)**2-(Y-ay-t*dy)**2
        h = np.where(q>0,np.maximum(h,np.sqrt(np.clip(q,0,None))*1.0+z),h)
    fingers = [(-.30,.12,-1.86,.40,.115),(-.10,.02,-1.66,.56,.125),(.12,.04,-1.52,.54,.122),(.32,.16,-1.28,.46,.105)]
    for bx,by,a,ln,r in fingers:
        x,y = bx,by; ang = a
        for k,l in enumerate((ln,ln*.78,ln*.62)):
            nx,ny = x+l*np.cos(ang),y+l*np.sin(ang)
            bone(x,y,nx,ny,r*(1-.16*k),r*(.86-.17*k),.02*k)
            bone(nx,ny,nx+1e-3,ny,r*(.89-.17*k),r*(.89-.17*k),.02*k) if k<2 else None
            x,y = nx,ny; ang += (.10 if bx>0 else -.06)
    bone(-.34,.55,-.72,.20,.17,.12,.05); bone(-.72,.20,-.88,-.18,.115,.06,.10)
    for bx,by,*_ in fingers: bone(bx*.55,.78,bx,by,.24,.15)
    bone(0,.75,0,1.9,.24,.21)
    alpha = np.clip(blur((h>-1).astype(float),1.3)*2-.5,0,1)
    g = np.where(h>-1,h,0)
    for p in ([(-.22,.25),(-.14,.55),(-.24,.85)],[(.30,.50),(.05,.56),(-.16,.50)]):
        g = g-.02*line(p,.03)
    v = light(g)*.92
    v *= 1-.45*np.clip((X-.05)/.6,0,1)
    v *= 1-.75*np.clip((Y-.95)/.7,0,1)
    outline = np.clip(1-np.abs(np.gradient(np.where(h>-1,h,0),axis=1)*18),0,1)
    v = blur(v,1.6)
    return tone_image(v*(.35+.65*outline),alpha*np.clip((2.05-Y)/.3,0,1))

if __name__ == "__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    from multiprocessing import Pool
    jobs = [(face,(k,o),f"{k}_{['still','scream'][o]}") for k in "ab" for o in (0,1)]+[(hand,(),"hand")]
    with Pool(3) as pool:
        for name,job in [(n,pool.apply_async(f,a)) for f,a,n in jobs]: job.get().save(OUT/f"{name}.png")
