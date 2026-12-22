"""Things that stand in one room only, drawn in the hand of V3: flat dark planes, torn edges, broken strokes of light.
Coordinates are the pixels of the finished room. Drawn at 3x, then the edges are pushed about by noise."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as blur, map_coordinates, rotate
INK,DARK,MID,FACE,LIT,PALE = (7,8,12),(13,17,27),(22,29,46),(33,43,66),(62,77,108),(128,144,170)
S = 3

class Prop:
    def __init__(self, x0, y0, x1, y1, seed=1):
        self.x0,self.y0,self.w,self.h = x0,y0,x1-x0,y1-y0
        self.im = Image.new("RGBA",(self.w*S,self.h*S),(0,0,0,0)); self.d = ImageDraw.Draw(self.im)
        self.r = np.random.default_rng(seed); self.seed = seed
    def at(self, pts): return [((x-self.x0)*S,(y-self.y0)*S) for x,y in pts]
    def poly(self, pts, c): self.d.polygon(self.at(pts),fill=(*c,255))
    def box(self, x0, y0, x1, y1, c): self.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],c)
    def oval(self, x, y, rx, ry, c): self.d.ellipse([*self.at([(x-rx,y-ry)])[0],*self.at([(x+rx,y+ry)])[0]],fill=(*c,255))
    def line(self, pts, c, w=2., gaps=.16):
        """A dry brush line: it swells, thins out and breaks."""
        pts = np.array(pts,float); seg = np.hypot(*np.diff(pts,axis=0).T); total = seg.sum(); u = 0.
        cum = np.r_[0,np.cumsum(seg)]
        P = lambda t: (np.interp(t,cum,pts[:,0]),np.interp(t,cum,pts[:,1]))
        while u < total:
            v = min(total,u+self.r.uniform(7,30))
            if self.r.random() > gaps:
                q = [P(t) for t in np.linspace(u,v,6)]; k = w*self.r.uniform(.6,1.3)
                self.d.line(self.at(q),fill=(*c,255),width=max(1,round(k*S)),joint="curve")
            u = v
    def rect(self, x0, y0, x1, y1, face, edge=LIT, ink=3.):
        self.box(x0-ink,y0-ink,x1+ink,y1+ink,INK); self.box(x0,y0,x1,y1,face)
        self.line([(x0,y1),(x0,y0),(x1,y0)],edge,1.8)
    def sweep(self, pts, c, n=12, w=5.):
        """Slanting light across a plane, clipped to `pts`."""
        m = Image.new("L",self.im.size,0); ImageDraw.Draw(m).polygon(self.at(pts),fill=255)
        k = Image.new("RGBA",self.im.size,(0,0,0,0)); keep = self.d; old = self.im; self.im,self.d = k,ImageDraw.Draw(k)
        a = np.array(pts); lo,hi = a.min(0),a.max(0)
        for i in range(n):
            x = self.r.uniform(lo[0],hi[0]); y = self.r.uniform(lo[1],hi[1]); L = self.r.uniform(.15,.5)*(hi[1]-lo[1])
            self.line([(x,y),(x-L*.8,y+L)],c,w*self.r.uniform(.4,1.4),.3)
        self.im,self.d = old,keep
        b = np.asarray(m)*(np.asarray(k)[...,3]/255.)*(np.asarray(old)[...,3]>0); self.im.paste(k.convert("RGB"),(0,0),Image.fromarray(b.astype(np.uint8)))
        self.d = ImageDraw.Draw(self.im)
    def ring(self, x, y, rx, ry, c, w=2., gaps=.12, a0=0., a1=6.3):
        self.line([(x+rx*np.cos(t),y+ry*np.sin(t)) for t in np.linspace(a0,a1,40)],c,w,gaps)
    def beam(self, a, b, w, c, e=LIT, ink=1.6):
        a,b = np.array(a,float),np.array(b,float); n = np.array([-(b-a)[1],(b-a)[0]]); n = n/np.hypot(*n)*w/2
        k = n*(1+2*ink/w); self.poly([a+k,b+k,b-k,a-k],INK); self.poly([a+n,b+n,b-n,a-n],c)
        s = n if n[1] < 0 or (n[1] == 0 and n[0] < 0) else -n; self.line([a+s*.85,b+s*.85],e,1.7)
    def put(self, wall, dim=1., torn=1.5, fade=1., tone=(1,1,1), shade=1.):
        a = np.asarray(self.im).astype(float); a[...,:3] *= np.array(tone); a[...,:3] *= a[...,3:]/255.
        r = np.random.default_rng(self.seed+9); H,W = a.shape[:2]
        n = [(lambda a,b: a/a.std()*.75+b/b.std()*.45)(blur(r.normal(size=(H,W)),13),blur(r.normal(size=(H,W)),4)) for _ in range(2)]; yy,xx = np.mgrid[0:H,0:W].astype(float)
        c = [yy+n[0]*torn*S*.5,xx+n[1]*torn*S*.5]
        a = np.stack([map_coordinates(a[...,i],c,order=1) for i in range(4)],-1)
        a = a.reshape(self.h,S,self.w,S,4).mean((1,3)); m = a[...,3:]/255.
        # V3: a few large torn shadows across everything, heavier toward the floor.
        q = blur(r.normal(size=(self.h+self.w,self.h+self.w)),(6,42)); q = rotate(q/q.std(),50,reshape=False,order=1,mode="wrap"); a0,b0 = (q.shape[0]-self.h)//2,(q.shape[1]-self.w)//2
        q = q[a0:a0+self.h,b0:b0+self.w]; q = q/q.std()+.35*blur(r.normal(size=(self.h,self.w)),2)*5; low = np.mgrid[0:self.h,0:self.w][0]/self.h
        dark = np.clip((q-.55+.9*low)*2.2,0,1); a[...,:3] *= (1-shade*(.16+.46*dark))[...,None]
        y0,x0 = self.y0,self.x0; cut = wall.p[y0:y0+self.h,x0:x0+self.w]; dry = wall.dry[y0:y0+self.h,x0:x0+self.w,None]
        cut[:] = cut*(1-m*fade)+a[...,:3]*dim*fade*(1+.07*dry)

def glow(wall, x, y, rx, ry, colour, power, brush=.3):
    yy,xx = np.mgrid[0:wall.p.shape[0],0:wall.w]; g = np.exp(-((xx-x)/rx)**2-((yy-y)/ry)**2)*power*.8
    wall.p += (g*np.clip(.62+brush*wall.dry,0,1.3))[...,None]*np.array(colour)

def mural(wall, x0, y0, x1, y1):
    """The landmark. Painted by the staff: the mountain, the shaft under it, the sun behind. Half of it has fallen off."""
    p = Prop(x0-10,y0-10,x1+10,y1+10,31); w,h = x1-x0,y1-y0; X = lambda u: x0+u*w; Y = lambda v: y0+v*h
    p.box(x0,y0,x1,y1,(27,37,56)); sun = (X(.60),Y(.40))
    for i in range(13):
        a = np.pi*(1.02+i*.08); b = a+.035
        p.poly([sun,(sun[0]+w*np.cos(a),sun[1]+w*np.sin(a)),(sun[0]+w*np.cos(b),sun[1]+w*np.sin(b))],(41,53,76))
    p.oval(*sun,h*.20,h*.20,(92,82,72)); p.oval(*sun,h*.155,h*.155,(118,101,80))
    p.poly([(x0,Y(.78)),(X(.14),Y(.55)),(X(.22),Y(.60)),(X(.42),Y(.20)),(X(.50),Y(.36)),(X(.57),Y(.29)),(X(.80),Y(.66)),(X(.88),Y(.60)),(x1,Y(.74)),(x1,y1),(x0,y1)],(13,19,33))
    p.poly([(X(.42),Y(.20)),(X(.50),Y(.36)),(X(.57),Y(.29)),(X(.66),Y(.45)),(X(.56),Y(.44)),(X(.51),Y(.55)),(X(.45),Y(.42)),(X(.38),Y(.47)),(X(.33),Y(.40))],(68,82,108))
    # The mine: a lit shaft, a cage, five small people and one more set apart.
    p.box(X(.485),Y(.58),X(.515),Y(.86),(46,58,82)); p.box(X(.30),Y(.84),X(.74),Y(.95),(40,50,72))
    for i,u in enumerate((.34,.385,.43,.565,.61,.69)):
        t = Y(.855); c = (10,13,21); p.oval(X(u),t,3.6,3.9,c); p.poly([(X(u)-5,t+4),(X(u)+5,t+4),(X(u)+6,Y(.95)),(X(u)-6,Y(.95))],c)
    p.oval(X(.5),Y(.87),6,6,(96,150,150))
    p.sweep([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],(33,44,67),9,3.)
    # Fallen plaster.
    r = np.random.default_rng(5)
    for cx,cy,R in ((.93,.12,64),(.80,.95,50),(.03,.93,58),(.19,.04,36)):
        a = np.linspace(0,2*np.pi,22)[:-1]; q = R*r.uniform(.6,1.15,21)
        pts = [(np.clip(X(cx)+k*np.cos(t)*1.35,x0-8,x1+8),np.clip(Y(cy)+k*np.sin(t),y0-8,y1+8)) for k,t in zip(q,a)]
        p.poly(pts,(10,12,18)); p.line(pts[3:12],(58,70,96),1.6,.35)
    p.line([(X(.93),Y(.2)),(X(.86),Y(.33)),(X(.885),Y(.46)),(X(.80),Y(.62)),(X(.82),Y(.78)),(X(.79),Y(.9))],INK,2.6,.04)
    p.line([(X(.86),Y(.33)),(X(.74),Y(.37)),(X(.70),Y(.48))],INK,1.8,.08)
    p.line([(x0,y1),(x0,y0),(x1,y0)],(54,66,92),2.,.3); p.put(wall,.92,2.,shade=.35)

def garland(wall, points, seed=3):
    """Barsbold's birthday, still up."""
    p = Prop(min(q[0] for q in points)-20,min(q[1] for q in points)-12,max(q[0] for q in points)+20,min(846,max(q[1] for q in points)+150),seed)
    colour = [(96,76,62),(72,86,112),(112,104,92),(58,70,96)]; k = 0
    for (ax,ay),(bx,by) in zip(points,points[1:]):
        t = np.linspace(0,1,24); sag = 46 if abs(bx-ax) > 90 else 4
        xs = ax+(bx-ax)*t; ys = ay+(by-ay)*t+sag*4*t*(1-t); p.line(list(zip(xs,ys)),(70,80,102),1.3,.05)
        for u in np.linspace(.07,.93,max(2,int(np.hypot(bx-ax,by-ay)/34))):
            if p.r.random() < .16: continue
            x,y = np.interp(u,t,xs),np.interp(u,t,ys); s = p.r.uniform(-4,4); L = p.r.uniform(17,23)
            p.poly([(x-9,y),(x+9,y+1),(x+s,y+L)],colour[k%4]); p.line([(x-9,y),(x+s,y+L)],INK,1.,.2); k += 1
    p.put(wall,.95,.9)

def urn(wall, x, floor):
    """The tea boiler on its stand."""
    p = Prop(x-70,floor-262,x+90,floor+6,41); t = floor-104
    for q in (-44,40): p.box(x+q,t,x+q+8,floor-1,INK); p.line([(x+q,t+6),(x+q,floor-4)],MID,2.)
    p.rect(x-54,t-8,x+58,t+2,FACE,PALE); p.box(x-40,floor-44,x+44,floor-38,DARK); p.line([(x-40,floor-44),(x+44,floor-44)],FACE,1.6)
    p.box(x-33,t-118,x+37,t-9,INK); p.box(x-30,t-112,x+34,t-12,MID); p.box(x-30,t-112,x-14,t-12,DARK); p.box(x+10,t-112,x+25,t-12,FACE)
    p.line([(x+18,t-108),(x+18,t-20)],PALE,2.4,.25); p.poly([(x-35,t-114),(x-22,t-132),(x+26,t-132),(x+39,t-114)],DARK); p.line([(x-22,t-132),(x+26,t-132),(x+39,t-114)],LIT,2.)
    p.box(x-3,t-142,x+8,t-132,INK); p.line([(x-30,t-86),(x+34,t-86)],INK,2.); p.line([(x-30,t-34),(x+34,t-34)],INK,2.)
    p.poly([(x-30,t-28),(x-48,t-26),(x-48,t-15),(x-41,t-15),(x-41,t-20),(x-30,t-20)],INK); p.line([(x-47,t-26),(x-31,t-28)],LIT,1.6)
    p.oval(x+2,t-60,9,9,INK); p.oval(x+2,t-60,6.5,6.5,LIT); p.line([(x+2,t-60),(x-2,t-64)],INK,1.4,0)
    p.box(x-54,t-20,x-42,t-9,(92,98,108)); p.box(x-54,t-20,x-51,t-9,INK)
    p.put(wall,.95)

def barricade(wall, x, floor):
    """A table on its side, benches jammed behind it, dragged from the left: someone kept the door shut."""
    p = Prop(x-150,floor-250,x+235,floor+30,51)
    def plank(a,b,w,c,e):
        a,b = np.array(a,float),np.array(b,float); n = np.array([-(b-a)[1],(b-a)[0]]); n = n/np.hypot(*n)*w/2; k = n*1.5
        p.poly([a+k,b+k,b-k,a-k],INK); p.poly([a+n*.8,b+n*.8,b-n*.8,a-n*.8],c); s = n if n[1] < 0 else -n; p.line([a+s*.8,b+s*.8],e,1.8)
    plank((x+40,floor-6),(x+176,floor-196),17,DARK,LIT); plank((x+66,floor-60),(x+96,floor-6),11,INK,FACE); plank((x+128,floor-128),(x+186,floor-92),11,INK,FACE)
    plank((x+196,floor-4),(x+112,floor-168),15,DARK,FACE); plank((x+150,floor-92),(x+214,floor-104),9,INK,MID)
    # Table top facing us, leaning.
    top = [(x-34,floor-150),(x+118,floor-138),(x+126,floor-2),(x-42,floor-2)]
    p.poly([(a+(-5 if a < x+40 else 5),b-(5 if b < floor-20 else -2)) for a,b in top],INK); p.poly(top,MID); p.sweep(top,FACE,16,6.)
    for u in (.34,.68): p.line([(x-37+u*0,floor-150+u*148),(x+121,floor-138+u*136)],INK,2.4,.05)
    p.line([top[3],top[0],top[1]],PALE,2.6,.14)
    # Three long scratches, from this side.
    for i in range(4): p.line([(x+22+i*15,floor-118+i*4),(x+8+i*15,floor-84),(x+2+i*14,floor-46-i*5)],INK,3.6,.02); p.line([(x+25+i*15,floor-116+i*4),(x+11+i*15,floor-84)],LIT,1.1,.3)
    plank((x-40,floor-140),(x-104,floor-128),11,INK,MID); plank((x-98,floor-134),(x-88,floor-92),9,INK,MID)
    for i in range(3): p.line([(x-52-i*16,floor+9+i*5),(x-140,floor+11+i*6)],(44,55,80),2.,.35)
    p.put(wall,.98)

def fridge(wall, x, floor):
    """Round-shouldered, door ajar, the only thing here still running."""
    p = Prop(x-70,floor-236,x+124,floor+8,61); t = floor-222
    body = [(x-52,floor-8),(x-52,t+22),(x-44,t+6),(x-28,t),(x+40,t),(x+56,t+6),(x+62,t+22),(x+62,floor-8)]
    p.poly([(a+np.sign(a-x)*4,b-(4 if b < floor-30 else -6)) for a,b in body],INK); p.poly(body,(38,46,60))
    p.box(x-44,t+16,x+54,floor-16,(20,28,36)); lit = [(x-40,t+20),(x+50,t+20),(x+50,floor-20),(x-40,floor-20)]; p.poly(lit,(80,97,98)); p.poly([(x-40,t+20),(x-22,t+30),(x-22,floor-30),(x-40,floor-20)],(50,63,67))
    for k in (62,108,154): p.line([(x-38,t+k),(x+50,t+k)],(30,38,46),3.4,.03)
    p.box(x-6,t+40,x+6,t+60,(28,36,40)); p.box(x-3,t+33,x+3,t+40,(28,36,40)); p.poly([(x+14,t+60),(x+42,t+60),(x+38,t+48),(x+18,t+48)],(36,42,46))
    p.poly([(x-14,t+106),(x+24,t+106),(x+20,t+90),(x-10,t+90)],(46,44,46)); p.line([(x-10,t+90),(x+20,t+90)],(150,144,128),2.4,.05)
    for q in (-4,5,14): p.line([(x+q,t+89),(x+q,t+80)],(132,116,92),1.8,0)   # a cake nobody cut
    p.box(x+8,t+136,x+34,t+152,(34,42,46))
    door = [(x+60,t+6),(x+98,t+20),(x+98,floor+2),(x+60,floor-10)]
    p.poly([(a+(3 if a > x+70 else 0),b+(3 if b > t+60 else -4)) for a,b in door],INK); p.poly(door,(27,34,47)); p.line([(x+61,t+8),(x+61,floor-14)],(120,138,138),2.6,.12); p.line([(x+61,t+6),(x+98,t+20)],LIT,1.8); p.box(x+90,t+88,x+95,t+122,LIT)
    p.put(wall,1.); glow(wall,x+4,floor-110,120,110,(20,27,28),.55)
    for i in range(26):
        r = np.random.default_rng(i); a = x-30+r.uniform(-60,70); y = floor+r.uniform(3,34)
        wall.p[int(y):int(y)+2,int(a):int(a+r.uniform(14,52))] = np.array((70,86,88))*r.uniform(.5,1.)

def clock(wall, x, y):
    p = Prop(x-34,y-34,x+34,y+60,71); p.oval(x,y,27,27,INK); p.oval(x,y,24,24,LIT); p.oval(x,y,20,20,(100,110,124)); p.poly([(x+2,y-3),(x+21,y-8),(x+16,y+14),(x+5,y+19)],(30,37,52))
    for i in range(12): a = i*np.pi/6; p.line([(x+16*np.cos(a),y+16*np.sin(a)),(x+19*np.cos(a),y+19*np.sin(a))],INK,1.6,0)
    p.line([(x,y),(x-8,y-7)],INK,2.6,0); p.line([(x,y),(x+3,y-16)],INK,1.8,0); p.line([(x-14,y-13),(x-2,y+2),(x-6,y+18)],INK,1.,.1); p.put(wall,.8,.7)

def lamp(wall, x, top, y, tilt=.0):
    """One bulb left over the painting."""
    p = Prop(x-90,top,x+90,y+40,81); p.line([(x-tilt*60,top),(x,y-22)],INK,3.,0); p.line([(x-tilt*60+1,top),(x+1,y-22)],MID,1.2,.2)
    c,s = np.cos(tilt),np.sin(tilt); R = lambda a,b: (x+a*c-b*s,y+a*s+b*c)
    p.poly([R(-46,12),R(-14,-20),R(14,-20),R(46,12)],INK); p.line([R(-44,10),R(-13,-18),R(13,-18)],LIT,2.); p.poly([R(-40,12),R(40,12),R(30,17),R(-30,17)],(214,176,118)); p.put(wall,1.)

def canteen(wall, s):
    f = wall.floor
    glow(wall,1555,470,300,200,(46,36,24),.62)
    mural(wall,1262,392,1822,650); glow(wall,1535,480,250,150,(74,54,32),.62,.12); lamp(wall,1500,150,352,.16)
    garland(wall,[(1000,424),(1262,398)]); garland(wall,[(1262,398),(1290,560)],8)
    urn(wall,1238,f); clock(wall,1925,440); barricade(wall,1985,f); fridge(wall,2290,f)
    p = Prop(1270,f-14,1860,f+34,91)  # plaster that came off the painting
    for i in range(34):
        x = 1290+p.r.beta(4,2)*520; y = f+p.r.uniform(-3,20); k = p.r.uniform(3,10); q = [(x+k*1.5*np.cos(t),y+k*.55*np.sin(t)-k*.3) for t in np.sort(p.r.uniform(0,6.28,6))]
        g = p.r.uniform(.45,.95); p.poly(q,tuple(int(v*g) for v in (74,84,102))); p.line(q[2:5],INK,1.2,.1)
    p.put(wall)

# ---- One landmark and one small story for every other room. ----

def text(p, x, y, words, size, c, worn=.35):
    """Stencilled paint."""
    from PIL import ImageFont
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",int(size*S))
    m = Image.new("L",p.im.size,0); ImageDraw.Draw(m).text(p.at([(x,y)])[0],words,font=f,fill=255)
    n = blur(p.r.normal(size=(p.im.size[1],p.im.size[0])),(16,10)); n = n/n.std(); keep = (np.asarray(m)/255.)*(n > -1.2+worn*1.6)
    p.im.paste(Image.new("RGBA",p.im.size,(*c,255)),(0,0),Image.fromarray((keep*255).astype(np.uint8))); p.d = ImageDraw.Draw(p.im)

def stairs(wall, s):
    f = wall.floor
    glow(wall,930,430,330,210,(16,22,38),.8); glow(wall,1420,460,200,200,(14,20,34),.7)
    # The depth, painted a man's height tall. The one number everybody here looked at.
    p = Prop(640,300,1010,620,101); text(p,650,300,"−2",236,(58,74,108),.12); p.line([(668,585),(960,585)],(58,74,108),7.,.2); p.put(wall,.9,2.5,shade=.4)
    # Fire board: the shovel and the hook hang there. Of the axe only the painted outline is left.
    p = Prop(1050,350,1330,f+6,102); p.rect(1070,372,1300,560,(44,30,33),(104,66,64)); p.sweep([(1070,372),(1300,372),(1300,560),(1070,560)],(60,38,40),10)
    p.beam((1108,392),(1108,520),6,MID); p.poly([(1094,508),(1122,508),(1120,546),(1108,556),(1096,546)],LIT)
    p.beam((1158,392),(1158,546),5,MID); p.line([(1158,394),(1172,388),(1176,402)],LIT,4.,0)
    p.line([(1226,396),(1226,540)],(86,66,68),2.,.25); p.line([(1226,402),(1262,392),(1266,430),(1226,424)],(86,66,68),2.,.2)
    p.poly([(1086,f-52),(1140,f-52),(1132,f-2),(1094,f-2)],INK); p.poly([(1090,f-49),(1136,f-49),(1129,f-5),(1097,f-5)],(58,36,38)); p.line([(1088,f-51),(1138,f-51)],(120,76,72),2.4); p.ring(1113,f-52,25,20,LIT,1.6,.2,3.14,6.28)
    p.put(wall,.95)
    # Gas masks: seven hooks, one mask, one on the floor.
    p = Prop(1360,380,1570,f+22,103); p.beam((1376,412),(1556,410),12,DARK,FACE)
    for i in range(7): p.line([(1388+i*26,414),(1388+i*26,426),(1394+i*26,430)],LIT,2.6,0)
    def mask(x,y,c):
        p.oval(x,y,17,21,INK); p.oval(x,y,14,18,c); p.oval(x-6,y-4,5.5,5.5,INK); p.oval(x+6,y-4,5.5,5.5,INK); p.oval(x-7,y-5,2,2,LIT); p.oval(x+5,y-5,2,2,LIT); p.box(x-6,y+9,x+6,y+25,INK); p.box(x-4,y+11,x+4,y+23,FACE)
    mask(1440,452,MID); mask(1510,f-8,FACE)
    p.beam((1384,f-52),(1484,f-48),9,MID); p.beam((1396,f-46),(1392,f-2),7,DARK,FACE); p.beam((1474,f-44),(1480,f-2),7,DARK,FACE); p.put(wall,.95)

def ward(wall, s):
    f = wall.floor; T = (.95,1.02,1.12)
    # The dead tube hangs by one hook.
    p = Prop(1500,120,1900,350,111); p.poly([(1512,122),(1880,122),(1884,262),(1800,246),(1700,268),(1600,240),(1518,262)],(9,9,10)); p.beam((1592,120),(1596,212),5,INK,DARK); p.beam((1598,214),(1816,318),20,DARK,FACE); p.line([(1604,228),(1804,324)],(60,78,104),6.,.12); p.line([(1812,124),(1830,170),(1816,214),(1838,250)],INK,3.,0); p.put(wall,1.,2.,1.,(.9,1.02,1.15))
    # The glass was broken from the inside: a man-high hole, and the shards lie out here.
    x0,x1,y0,y1 = 1553,1966,334,566
    p = Prop(x0-6,y0-6,x1+8,y1+60,112); p.box(x0,y0,x1,y1,(35,50,76)); p.sweep([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],(42,59,88),9,8.)
    c = (1752,466); r = p.r; hole = [(c[0]+k*np.cos(t),c[1]+min(k*.74,96 if np.sin(t)>0 else 120)*np.sin(t)) for t,k in zip(np.linspace(0,6.1,22),r.uniform(104,168,22))]
    p.poly(hole,(4,5,9)); p.line(hole+[hole[0]],(120,150,196),2.6,.12)
    for t in np.linspace(.2,6.2,15):
        k = r.uniform(120,150); q = [(c[0]+k*np.cos(t),c[1]+k*.72*np.sin(t))]
        for _ in range(3): q.append((q[-1][0]+r.uniform(18,46)*np.cos(t+r.uniform(-.3,.3)),q[-1][1]+r.uniform(14,34)*np.sin(t+r.uniform(-.3,.3))))
        p.line([(np.clip(a,x0,x1),np.clip(b,y0,y1)) for a,b in q],(104,132,178),1.5,.08)
    # Long marks of a hand over the sill.
    for i in range(4): p.line([(1716+i*13,y1-26),(1712+i*14,y1+8),(1706+i*15,y1+44-i*4)],(6,7,11),5.,.03)
    p.put(wall,1.,1.)
    # Wheelchair on its side.
    p = Prop(1560,f-190,1900,f+26,113); w = (1786,f-58); p.ring(*w,56,56,INK,9.,0); p.ring(*w,56,56,LIT,2.8,.08); p.oval(*w,7,7,LIT)
    for t in np.linspace(0,6.28,11)[:-1]: p.line([w,(w[0]+53*np.cos(t),w[1]+53*np.sin(t))],FACE,1.3,.05)
    p.poly([(1662,f-92),(1756,f-66),(1744,f-30),(1650,f-52)],INK); p.poly([(1667,f-88),(1751,f-65),(1741,f-36),(1656,f-55)],MID); p.beam((1664,f-90),(1610,f-150),7,FACE,LIT); p.beam((1610,f-150),(1584,f-136),6,FACE,LIT); p.beam((1652,f-52),(1614,f-6),6,FACE,LIT); p.beam((1742,f-34),(1700,f-4),6,DARK,LIT); p.ring(1622,f-14,14,14,LIT,3.,0)
    p.line([(1684,f-80),(1700,f-30),(1676,f+4),(1640,f+12)],(66,72,84),5.,.05); p.put(wall,1.,1.5,1.,T)
    p = Prop(1520,f-12,2010,f+36,114)
    for i in range(46):
        x = 1540+r.beta(2,2)*450; y = f+r.uniform(-2,28); k = r.uniform(3,11); p.poly([(x,y),(x+k*1.5,y-k*.5),(x+k*.7,y+k*.4)],[(120,150,190),(70,92,130),(44,58,86)][i%3])
    p.put(wall)

def workshop(wall, s):
    f = wall.floor; T = (.96,1.02,1.12)
    glow(wall,1000,420,360,200,(16,24,42),.9)
    # Chain hoist on its rail: a motor block it never put down.
    p = Prop(640,120,1390,560,121); p.box(650,150,1380,172,INK); p.box(650,153,1380,168,DARK); p.line([(650,152),(1380,152)],LIT,2.4)
    p.rect(1078,166,1150,212,MID); p.oval(1096,210,9,9,INK); p.oval(1132,210,9,9,INK)
    for y in range(214,340,13): p.ring(1100,y,4,7,LIT if y%2 else FACE,2.6,0); p.ring(1128,y+6,4,7,FACE,2.6,0)
    p.box(1098,338,1130,362,INK); p.box(1101,341,1127,359,LIT); p.ring(1114,378,13,15,LIT,6.,0,-1.2,3.6)
    p.line([(1114,392),(1060,432)],LIT,3.,0); p.line([(1114,392),(1170,430)],LIT,3.,0)
    p.rect(1040,430,1190,520,FACE,PALE); p.sweep([(1040,430),(1190,430),(1190,520),(1040,520)],LIT,8)
    for i in range(4): p.oval(1062+i*35,468,12,12,INK); p.oval(1062+i*35,468,8,8,(9,10,15)); p.box(1056+i*35,412,1068+i*35,430,DARK); p.line([(1056+i*35,412),(1068+i*35,412)],LIT,2.)
    p.box(1058,520,1172,540,DARK); p.oval(1202,474,17,24,DARK); p.ring(1202,474,17,24,LIT,2.,.1)
    p.line([(1230,172),(1236,330),(1228,470)],INK,4.,0); p.line([(1232,172),(1238,330),(1230,470)],MID,1.6,.2); p.rect(1220,468,1240,508,(66,44,40),(130,86,72)); p.put(wall,1.,1.5,1.,T)
    # Lathe.
    p = Prop(640,f-240,1010,f+10,122); p.rect(660,f-96,736,f-2,MID); p.rect(900,f-96,968,f-2,MID); p.rect(654,f-122,980,f-98,FACE,PALE)
    p.rect(660,f-214,752,f-124,MID,LIT); p.oval(774,f-168,31,31,INK); p.oval(772,f-168,27,27,FACE); p.oval(774,f-168,11,11,INK)
    for t in (0,2.1,4.2): p.box(772+19*np.cos(t)-5,f-168+19*np.sin(t)-5,772+19*np.cos(t)+5,f-168+19*np.sin(t)+5,LIT)
    p.line([(784,f-168),(886,f-168)],PALE,7.,.02); p.rect(884,f-192,944,f-124,DARK); p.ring(958,f-160,17,17,LIT,3.4,0); p.line([(958,f-178),(958,f-142)],LIT,2.4,0)
    p.rect(816,f-148,856,f-124,DARK); p.beam((836,f-150),(830,f-164),6,LIT); p.oval(684,f-190,6,6,(120,60,48)); p.oval(704,f-190,6,6,LIT)
    for i in range(18): a = p.r.uniform(780,890); p.ring(a,f-p.r.uniform(0,6),p.r.uniform(3,8),4,LIT,1.3,.2)
    p.put(wall,1.,1.4,1.,T)
    # Leather apron and welding mask: his own hook.
    p = Prop(1240,300,1390,640,123); p.beam((1262,350),(1372,350),9,DARK); p.poly([(1284,354),(1338,354),(1352,420),(1348,560),(1276,566),(1272,420)],INK); p.poly([(1288,358),(1334,358),(1347,422),(1343,554),(1281,560),(1277,422)],(52,44,42)); p.line([(1300,430),(1302,520)],INK,3.,.1); p.line([(1288,358),(1277,422),(1280,552)],(98,82,72),2.)
    p.poly([(1340,360),(1378,360),(1382,402),(1362,424),(1342,402)],INK); p.poly([(1343,363),(1375,363),(1378,400),(1362,418),(1346,400)],MID); p.box(1349,376,1373,388,(8,9,13)); p.line([(1349,375),(1373,375)],PALE,1.8); p.put(wall,1.,1.5,1.,T)

def power(wall, s):
    f = wall.floor; cx = 1700
    glow(wall,1500,470,400,220,(17,21,36),.95)
    # The diesel: flywheel taller than a man's chest, and it is still warm.
    p = Prop(1130,150,2060,f+12,131)
    p.rect(1210,f-34,1960,f-2,DARK,FACE); p.rect(1270,f-190,1590,f-36,MID,LIT); p.sweep([(1270,f-190),(1590,f-190),(1590,f-36),(1270,f-36)],FACE,14,6.)
    for i in range(4):
        x = 1300+i*70; p.rect(x,f-262,x+50,f-194,FACE,LIT); p.box(x+18,f-284,x+32,f-264,DARK); p.line([(x+4,f-240),(x+46,f-240)],INK,2.4); p.line([(x+4,f-222),(x+46,f-222)],INK,2.4); p.line([(x+25,f-284),(x+25,f-300),(x+60,f-306)],MID,4.,0); p.oval(x+26,f-118,19,19,INK); p.oval(x+26,f-118,14,14,DARK)
    p.beam((1284,f-312),(1600,f-312),20,FACE); p.beam((1590,f-316),(1640,f-420),20,FACE); p.beam((1640,f-412),(1640,152),22,FACE); p.line([(1590,f-300),(1636,f-398)],(150,74,48),3.,.35)
    p.rect(1770,f-206,1930,f-36,MID,LIT); 
    for i in range(7): p.box(1786+i*19,f-184,1796+i*19,f-84,INK)
    p.line([(1772,f-150),(1930,f-150)],FACE,2.)
    p.ring(cx,f-140,112,112,INK,28.,0); p.ring(cx,f-140,112,112,FACE,20.,0); p.ring(cx,f-140,121,121,PALE,2.8,.18,2.6,6.2); p.ring(cx,f-140,101,101,INK,2.4,0)
    for t in np.linspace(.3,6.58,6)[:-1]: p.beam((cx+18*np.cos(t),f-140+18*np.sin(t)),(cx+99*np.cos(t),f-140+99*np.sin(t)),17,MID)
    p.oval(cx,f-140,24,24,INK); p.oval(cx,f-140,19,19,LIT); p.oval(cx,f-140,8,8,INK)
    p.line([(1590,f-60),(1660,f-34)],INK,3.); p.put(wall,1.)
    # Starting batteries in glass, one of them burst.
    p = Prop(1140,f-150,1214,f+30,132); p.rect(1146,f-70,1206,f-60,MID)
    for i in range(3): x = 1147+i*20; p.rect(x,f-112,x+16,f-72,(30,52,56),(104,140,138),2.); p.box(x+2,f-98 if i<2 else f-78,x+14,f-74,(52,86,84)); p.box(x+5,f-120,x+11,f-113,(120,70,52))
    p.beam((1152,f-58),(1152,f-2),5,DARK); p.beam((1200,f-58),(1200,f-2),5,DARK); p.line([(1190,f-70),(1188,f-20),(1180,f+8),(1160,f+16)],(52,86,84),4.,.1); p.put(wall)
    # Fuel drum with a hand pump.
    p = Prop(1970,f-200,2076,f+8,133); p.box(1984,f-132,2058,f-2,INK); p.box(1988,f-128,2054,f-5,(50,38,36)); p.box(1988,f-128,2002,f-5,(34,27,28)); p.line([(2040,f-122),(2040,f-12)],(112,82,70),3.,.2)
    for y in (f-90,f-46): p.line([(1986,y),(2056,y)],INK,3.,0)
    p.beam((2018,f-130),(2018,f-178),7,MID); p.line([(2018,f-176),(2044,f-184)],LIT,4.,0); p.line([(2018,f-166),(1996,f-160),(1990,f-140)],LIT,3.,0); p.put(wall)

def holding(wall, s):
    f = wall.floor
    glow(wall,1290,450,360,190,(20,27,44),1.); glow(wall,1700,470,190,200,(15,20,34),.8)
    # He counted. Rows of five, then the rows lose their order.
    p = Prop(1030,300,1560,640,141); r = p.r; c = (96,116,152)
    for row in range(6):
        for g in range(8):
            if row*8+g > 41: break
            x = 1056+g*58+(0 if row < 4 else r.uniform(-9,9)); y = 318+row*48+(0 if row < 4 else r.uniform(-8,8)); k = 1. if row < 4 else r.uniform(.7,1.4)
            for i in range(4): p.line([(x+i*9,y),(x+i*9+r.uniform(-2,2),y+30*k)],c,2.6,.12)
            p.line([(x-6,y+24*k),(x+34,y+5)],c,2.6,.1)
    p.put(wall,.9,1.2,shade=.4)
    # His daughter's drawing, torn and stuck together again.
    p = Prop(1566,378,1700,500,142); p.poly([(1580,392),(1684,398),(1680,486),(1576,480)],INK); p.poly([(1583,395),(1681,401),(1677,483),(1579,477)],(128,124,114)); p.line([(1634,396),(1626,424),(1638,450),(1630,482)],INK,2.6,.05)
    b = (52,60,92); p.poly([(1592,456),(1592,434),(1606,420),(1620,434),(1620,456)],(122,74,62)); p.oval(1664,418,8,8,(164,128,72))
    for x,k in ((1644,30),(1658,20)): p.oval(x,468-k,5,5,b); p.line([(x,473-k),(x,470)],b,2.4,0); p.line([(x-7,480-k),(x+7,480-k)],b,2.,0)
    p.line([(1649,456),(1654,458)],b,2.,0); p.box(1626,392,1640,402,(96,100,104)); p.put(wall,.8,1.2,shade=.3)
    # Basin, and a mirror nobody wanted to look into.
    p = Prop(1730,330,1890,f+4,143); p.rect(1764,352,1846,470,(44,58,80)); p.line([(1802,408),(1764,364)],INK,2.2,0); p.line([(1802,408),(1846,380)],INK,2.2,0); p.line([(1802,408),(1792,470)],INK,2.2,0); p.line([(1802,408),(1840,452)],INK,2.2,0); p.poly([(1802,408),(1846,380),(1846,420)],(8,9,14)); p.line([(1778,440),(1796,384)],LIT,3.,.2)
    p.line([(1806,504),(1806,520),(1790,520)],LIT,5.,0); p.poly([(1750,536),(1862,536),(1846,584),(1766,584)],INK); p.poly([(1755,540),(1857,540),(1842,580),(1770,580)],(80,92,110)); p.line([(1750,537),(1862,537)],PALE,3.,.08); p.box(1798,584,1814,f-2,INK); p.box(1801,584,1809,f-2,MID); p.line([(1784,546),(1788,574)],(96,72,58),3.,.2); p.put(wall)
    # A stool, and the tea somebody brought every evening.
    p = Prop(1420,f-120,1540,f+4,144); p.rect(1446,f-64,1516,f-54,FACE,PALE); p.beam((1454,f-52),(1446,f-3),6,MID); p.beam((1508,f-52),(1516,f-3),6,MID); p.line([(1452,f-24),(1510,f-24)],FACE,2.4)
    p.box(1460,f-104,1480,f-65,INK); p.box(1462,f-100,1478,f-66,MID); p.line([(1474,f-98),(1474,f-68)],PALE,2.); p.box(1464,f-110,1476,f-103,LIT); p.box(1488,f-82,1504,f-65,(132,128,116)); p.ring(1506,f-74,5,5,(132,128,116),2.4,0); p.put(wall)

def morgue(wall, s):
    f = wall.floor
    glow(wall,1190,520,330,170,(17,24,34),.9)
    # Steriliser: the round door of the small room.
    p = Prop(930,430,1190,f+8,151); p.rect(956,f-54,1150,f-4,DARK,FACE); p.box(944,f-238,1164,f-54,INK); p.box(948,f-234,1160,f-58,MID); p.sweep([(948,f-234),(1160,f-234),(1160,f-58),(948,f-58)],FACE,9)
    p.oval(1054,f-146,80,80,INK); p.oval(1054,f-146,74,74,FACE); p.ring(1054,f-146,76,76,PALE,2.4,.2,2.8,5.6); p.ring(1054,f-146,56,56,INK,3.,.05); p.oval(1054,f-146,14,14,INK)
    for t in np.linspace(.5,6.78,6)[:-1]: p.beam((1054,f-146),(1054+44*np.cos(t),f-146+44*np.sin(t)),8,LIT,PALE)
    p.oval(978,f-256,17,17,INK); p.oval(978,f-256,13,13,(96,104,112)); p.line([(978,f-256),(986,f-264)],INK,2.4,0); p.line([(1110,f-238),(1110,f-290),(1150,f-300)],FACE,6.,0); p.put(wall)
    # Hanging scale.
    p = Prop(1206,250,1330,f-130,152); p.line([(1268,250),(1268,400)],LIT,2.2,.05); p.oval(1268,428,30,30,INK); p.oval(1268,428,25,25,(110,118,126)); p.line([(1268,428),(1268,410)],(120,50,44),2.6,0)
    for t in np.linspace(0,6.28,9): p.line([(1268+18*np.cos(t),428+18*np.sin(t)),(1268+23*np.cos(t),428+23*np.sin(t))],INK,1.6,0)
    p.line([(1268,456),(1226,530)],LIT,1.8,0); p.line([(1268,456),(1310,530)],LIT,1.8,0); p.poly([(1218,528),(1318,528),(1300,554),(1236,554)],INK); p.poly([(1222,531),(1314,531),(1297,550),(1239,550)],FACE); p.line([(1219,529),(1317,529)],PALE,2.6,.08); p.put(wall)
    # What they came in with: a sack of clothes, a pair of boots and a number.
    p = Prop(1330,f-150,1462,f+8,153); p.poly([(1350,f-3),(1342,f-60),(1362,f-104),(1384,f-112),(1408,f-100),(1424,f-52),(1416,f-3)],INK); p.poly([(1354,f-6),(1347,f-60),(1366,f-100),(1404,f-97),(1419,f-52),(1412,f-6)],(50,50,54)); p.line([(1366,f-98),(1384,f-108),(1404,f-96)],LIT,2.6); p.line([(1372,f-80),(1364,f-30)],INK,2.4,.1); p.line([(1396,f-82),(1404,f-24)],INK,2.4,.1); p.box(1376,f-86,1398,f-70,(140,132,112)); p.line([(1387,f-102),(1387,f-86)],PALE,1.4,0)
    for x in (1426,1442): p.poly([(x,f-44),(x+11,f-44),(x+11,f-14),(x+20,f-9),(x+20,f-2),(x,f-2)],INK); p.line([(x+2,f-41),(x+2,f-6)],FACE,2.,0)
    p.put(wall)

def vent(wall, s):
    f = wall.floor; r = np.random.default_rng(3)
    # The wall has come in. Behind it is the mine this place was built on.
    p = Prop(640,170,1210,f+34,161); c = (920,500)
    hole = [(c[0]+q*np.cos(t)*1.5,min(f+2,c[1]+q*np.sin(t)*1.45)) for t,q in zip(np.linspace(3.0,9.28,30),r.uniform(136,170,30))]
    p.poly([(c[0]+(a-c[0])*1.10,c[1]+(b-c[1])*1.10) for a,b in hole],(34,42,60)); p.poly(hole,(5,6,9))
    for k,shade in ((.86,(10,12,18)),(.62,(15,18,27)),(.40,(9,11,16))): p.poly([(c[0]+(a-c[0])*k,c[1]+30+(b-c[1]-30)*k) for a,b in hole],shade)
    # Pit props, the nearest one broken.
    for x,w,h,shade in ((846,13,250,(50,40,36)),(992,13,250,(50,40,36)),(884,8,170,(30,26,27)),(960,8,170,(30,26,27))): p.beam((x,f-6 if w > 8 else f-40),(x+(4 if x < 920 else -4),f-h),w,shade,(104,84,68) if w > 8 else (54,46,44))
    p.beam((830,f-254),(1010,f-250),15,(56,45,40),(112,90,72)); p.beam((872,f-172),(972,f-170),8,(30,26,27),(54,46,44))
    p.line([(920,f-246),(920,f-206)],LIT,1.8,0); p.oval(920,f-194,10,13,INK); p.oval(920,f-194,6,8,(96,74,48))
    p.line([(884,f-6),(906,f-42)],LIT,2.6,.1); p.line([(958,f-6),(934,f-42)],LIT,2.6,.1)
    p.line([(a,b) for a,b in hole[4:27]],(84,100,136),3.,.22)
    for i in range(34):
        side = r.choice([-1,1]); x = c[0]+side*r.uniform(110,265); k = r.uniform(7,30)*(1.3-abs(x-c[0])/400); y = f+r.uniform(-2,14)
        q = [(x+k*1.3*np.cos(t),y-k*.5+k*.75*np.sin(t)) for t in np.sort(r.uniform(0,6.28,7))]; p.poly([(a+(a-x)*.12,b+(b-y+k*.5)*.12) for a,b in q],INK); p.poly(q,[(30,37,54),(42,52,74),(22,27,40)][i%3]); p.line(q[3:6],LIT,1.8,.15)
    p.put(wall,1.,2.)
    # The railing it tore away.
    p = Prop(590,540,1640,f+6,162)
    for a,b in (((600,574),(700,574)),((700,574),(752,622)),((600,652),(690,652)),((690,652),(724,694)),((1636,574),(1164,574)),((1164,574),(1116,612)),((1636,652),(1180,652))): p.beam(a,b,7,DARK,LIT)
    for x in (640,1186,1330,1480,1620): p.beam((x,574),(x,f-2),8,DARK,FACE)
    p.put(wall)
    # Filter drums, one opened: grey felt.
    p = Prop(1216,f-172,1560,f+6,163)
    for i,x in enumerate((1262,1360,1466)):
        h = (128,150,116)[i]; p.box(x-42,f-h-4,x+42,f-2,INK); p.box(x-38,f-h,x+38,f-5,(MID,FACE,MID)[i]); p.box(x-38,f-h,x-22,f-5,DARK); p.line([(x+24,f-h+6),(x+24,f-12)],LIT,2.8,.2)
        for y in (.3,.7): p.line([(x-40,f-h*y),(x+40,f-h*y)],INK,3.,0)
        p.oval(x,f-h,39,8,LIT if i != 2 else INK); p.oval(x,f-h,35,6,FACE if i != 2 else (72,74,78))
    p.put(wall)

def lift(wall, s):
    f = wall.floor; r = np.random.default_rng(4)
    glow(wall,770,450,260,220,(17,22,36),.9)
    # Below, the old mine still shows: props, rails, and a wagon nobody emptied.
    p = Prop(480,200,1080,f+34,171); W,E = (48,39,36),(104,84,68)
    p.beam((536,f),(548,268),24,W,E); p.beam((1018,f),(1004,262),24,W,E); p.beam((512,262),(1044,254),27,W,E); p.beam((552,356),(620,276),14,W,E); p.beam((1002,350),(938,272),14,W,E)
    for x in (560,650,740,830,920,1010): p.box(x,f+3,x+44,f+12,(36,30,30)); p.line([(x,f+3),(x+44,f+3)],(74,62,54),2.)
    p.line([(490,f),(1076,f)],PALE,4.,.05); p.line([(490,f+5),(1076,f+5)],INK,2.,0)
    for x in (686,866): p.oval(x,f-22,24,24,INK); p.oval(x,f-22,20,20,FACE); p.oval(x,f-22,8,8,INK); p.ring(x,f-22,20,20,LIT,2.,.2,2.8,5.8)
    tub = [(636,f-150),(916,f-150),(890,f-36),(662,f-36)]; p.poly([(a+(-5 if a<776 else 5),b+(-4 if b<f-90 else 4)) for a,b in tub],INK); p.poly(tub,(44,46,58)); p.sweep(tub,(62,62,72),16,7.); p.line([(630,f-152),(922,f-152)],(130,120,112),4.,.1)
    for x in (712,776,840): p.line([(x,f-146),(x,f-40)],INK,4.,0)
    for i in range(6): x = 650+i*50; p.oval(x,f-138,3,3,LIT)
    heap = [(644,f-154)]+[(x,f-160-52*np.sin((x-644)/264*np.pi)-r.uniform(0,16)) for x in range(664,900,20)]+[(908,f-154)]; p.poly([(a,b-4) for a,b in heap],INK); p.poly(heap,(28,33,46))
    for i in range(24): x = r.uniform(668,888); y = f-158-r.uniform(0,44)*np.sin((x-644)/264*np.pi); k = r.uniform(5,13); p.line([(x-k,y),(x-k*.2,y-k*.6),(x+k,y-k*.1)],LIT if i%3 else FACE,2.2,.1)
    p.put(wall); 
    # Among the grey stones, one with a little of the light in it.
    p = Prop(790,f-226,850,f-176,172); p.poly([(806,f-196),(818,f-210),(832,f-202),(830,f-188),(812,f-186)],(70,122,124)); p.line([(806,f-196),(818,f-210),(832,f-202)],(150,196,190),2.,0); p.put(wall); glow(wall,819,f-198,42,34,(26,52,54),.9,.1)
    p = Prop(556,f-190,640,f+4,173); p.beam((566,f-3),(612,f-160),7,(56,45,40),(112,90,72)); p.line([(580,f-150),(612,f-166),(638,f-150)],PALE,6.,0); p.put(wall)

def rest(wall, s):
    f = wall.floor
    glow(wall,1330,480,380,190,(17,22,36),.95)
    # Bunks: two men slept here, one above the other.
    p = Prop(880,300,1206,f+6,181)
    for x in (896,1186): p.beam((x,336),(x,f-3),10,DARK,LIT)
    for y,mess in ((470,0),(f-86,1)):
        p.box(890,y,1192,y+14,INK); p.line([(892,y+1),(1190,y+1)],LIT,2.); p.poly([(904,y-22),(1180,y-24),(1184,y),(900,y)],INK); p.poly([(906,y-19),(1178,y-21),(1181,y-2),(903,y-2)],FACE if mess else MID)
        p.poly([(910,y-22),(966,y-40),(980,y-22),(974,y-8),(912,y-8)],(92,98,108)); p.line([(912,y-24),(966,y-40),(980,y-24)],PALE,2.)
        if mess: p.poly([(1010,y-26),(1130,y-32),(1172,y-8),(1160,y+52),(1118,y+30),(1092,y+60),(1064,y+22),(1020,y+14)],INK); p.poly([(1014,y-22),(1128,y-28),(1167,y-6),(1156,y+44),(1118,y+22),(1092,y+51),(1066,y+16),(1024,y+9)],(48,56,74)); p.line([(1014,y-22),(1128,y-28),(1167,y-6)],LIT,2.4)
    for x in (1140,1168): p.line([(x,480),(x,f-90)],LIT,3.,.03)
    for y in (510,548,586,624): p.line([(1140,y),(1168,y)],LIT,3.,0)
    p.put(wall)
    # Washing.
    p = Prop(1200,330,1700,560,182); q = np.linspace(0,1,20); p.line([(1206+480*t,356+44*4*t*(1-t)*.7) for t in q],LIT,1.8,.04)
    def hang(x,y,pts,c): p.poly([(x+a*1.06,y+b*1.03) for a,b in pts],INK); p.poly([(x+a,y+b) for a,b in pts],c); p.line([(x+a,y+b) for a,b in pts[:2]],PALE,2.); 
    hang(1270,376,[(-26,0),(26,2),(40,26),(28,34),(24,22),(22,92),(-22,90),(-24,22),(-30,32),(-40,22)],(70,78,94)); hang(1376,387,[(-22,0),(22,0),(20,88),(4,88),(0,30),(-6,88),(-22,86)],(38,46,64)); hang(1470,386,[(-8,0),(8,0),(8,30),(20,42),(16,48),(-6,40)],(96,92,86)); hang(1500,383,[(-8,0),(8,0),(8,30),(20,42),(16,48),(-6,40)],(96,92,86)); hang(1590,374,[(-34,0),(34,-4),(32,70),(-32,76)],(84,62,56)); p.put(wall)
    # The landmark: a game of chess, stopped. One stool is pushed back.
    p = Prop(1236,f-190,1560,f+6,183); p.rect(1316,f-108,1470,f-96,FACE,PALE); p.beam((1392,f-94),(1392,f-14),13,MID); p.beam((1346,f-5),(1440,f-5),9,DARK)
    p.box(1336,f-118,1450,f-109,INK)
    for i in range(8): p.box(1339+i*13.5,f-117,1352+i*13.5,f-111,(126,118,102) if i%2 else (40,36,40))
    for i,(x,h,c) in enumerate(((1342,18,1),(1357,27,1),(1371,16,1),(1392,22,1),(1412,17,0),(1428,31,0),(1441,18,0))):
        k = (150,142,124) if c else (30,30,40); p.poly([(x-5,f-118),(x+5,f-118),(x+2.4,f-118-h*.7),(x-2.4,f-118-h*.7)],k); p.oval(x,f-118-h*.8,3.6,4.2,k)
        if not c: p.line([(x+2,f-120),(x+3,f-118-h*.8)],LIT,1.3,0)
    p.line([(1400,f-120),(1414,f-124)],(150,142,124),5.,0)
    p.rect(1262,f-58,1314,f-49,MID,LIT); p.beam((1270,f-47),(1264,f-3),6,DARK); p.beam((1306,f-47),(1312,f-3),6,DARK)
    p.beam((1500,f-10),(1550,f-22),9,MID); p.beam((1504,f-14),(1494,f-54),6,DARK); p.beam((1546,f-24),(1540,f-62),6,DARK); p.put(wall)
    # Guitar against the wall, one string gone.
    p = Prop(1600,f-250,1720,f+6,184); p.beam((1664,f-120),(1690,f-226),9,(50,40,38),(108,86,68)); p.beam((1688,f-224),(1693,f-244),13,DARK); p.oval(1650,f-50,40,44,INK); p.oval(1650,f-50,36,40,(76,54,42)); p.oval(1660,f-98,29,32,INK); p.oval(1660,f-98,25,28,(76,54,42)); p.poly([(1630,f-84),(1682,f-84),(1680,f-66),(1624,f-66)],(76,54,42)); p.oval(1656,f-78,12,12,INK); p.ring(1650,f-50,35,39,(144,104,72),2.,.2,2.,4.6); p.box(1634,f-40,1662,f-34,INK)
    for i in (-3,0,3): p.line([(1648+i,f-38),(1690+i*.5,f-228)],(140,130,112),.9,.04)
    p.put(wall)
    # Shelf with a radio.
    p = Prop(1716,400,1860,500,185); p.beam((1724,488),(1850,488),9,DARK); p.rect(1740,434,1824,482,(62,48,42),(134,100,74)); p.box(1746,440,1784,476,INK)
    for i in range(5): p.line([(1748,444+i*7),(1782,444+i*7)],(98,76,60),2.,0)
    p.oval(1804,454,10,10,(120,112,96)); p.line([(1804,454),(1810,447)],INK,1.8,0); p.oval(1796,474,3.4,3.4,LIT); p.oval(1812,474,3.4,3.4,LIT); p.line([(1820,434),(1848,404)],LIT,1.8,0); p.put(wall)

def office(wall, s):
    safe(wall,s); f = wall.floor
    glow(wall,700,480,420,190,(17,22,36),.95)
    # Bookcase with a gap where the last volume was.
    p = Prop(300,f-330,540,f+4,191); p.rect(320,f-318,520,f-3,DARK,LIT); r = p.r
    for k in range(4):
        y = f-238+k*76; p.box(326,y-72,514,y,(9,10,16)); p.line([(326,y+2),(514,y+2)],FACE,3.4,.04); x = 330
        while x < 500:
            w = r.uniform(8,17); h = r.uniform(42,62); c = [(52,42,46),(36,46,66),(58,58,62),(30,40,44),(70,56,44)][r.integers(5)]
            if not (k == 1 and 408 < x < 440) and r.random() > .06: p.box(x,y-h,x+w-1.5,y,c); p.line([(x+2,y-h+8),(x+w-4,y-h+8)],tuple(int(v*1.7) for v in c),1.4,0)
            x += w
    p.put(wall)
    # The landmark: the mountain cut open, floor by floor. The lowest one has no label.
    p = Prop(580,f-330,1020,f+6,192); p.rect(610,f-96,990,f-82,FACE,PALE); p.beam((634,f-80),(626,f-3),9,DARK); p.beam((966,f-80),(974,f-3),9,DARK); p.beam((632,f-34),(968,f-34),6,DARK,FACE)
    m = [(620,f-98),(664,f-158),(700,f-176),(748,f-262),(788,f-306),(822,f-268),(862,f-240),(906,f-166),(946,f-146),(982,f-98)]; p.poly([(a+(a-800)*.02,b-4) for a,b in m],INK); p.poly(m,(44,54,74)); p.sweep(m,(60,72,98),20,7.); p.poly([(748,f-262),(788,f-306),(822,f-268),(806,f-256),(790,f-268),(770,f-250)],(136,146,164)); p.line(m[2:8],PALE,2.6,.15)
    cut = [(692,f-99),(706,f-204),(870,f-204),(890,f-99)]; p.poly(cut,INK)
    for i,(y,c) in enumerate(((f-198,(96,84,62)),(f-172,(66,84,112)),(f-146,(66,84,112)),(f-120,(48,36,36)))):
        a = 704-i*3; b = 872+i*4; p.box(a,y,b,y+19,(20,25,37)); x = a+3
        for w in ((38,56,44,22),(52,30,50,28),(30,46,40,44),(60,34,62,8))[i]: p.box(x,y+3,x+w-3,y+17,c if (x//10)%3 else tuple(v//2 for v in c)); x += w
        p.line([(a,y+20),(b,y+20)],LIT,1.6,.05)
        if i < 3: p.box(896+i*6,y+4,924+i*6,y+13,(130,124,108))
    p.box(780,f-204,790,f-100,(120,136,160)); p.put(wall)
    # She had begun to burn it: a bin, black paper, one page that did not catch.
    p = Prop(1026,f-110,1190,f+26,193); p.poly([(1050,f-74),(1112,f-74),(1104,f-2),(1058,f-2)],INK); p.poly([(1053,f-71),(1109,f-71),(1101,f-5),(1061,f-5)],MID); p.line([(1049,f-75),(1113,f-75)],LIT,3.,.05)
    for x,h in ((1056,96),(1074,104),(1092,92)): p.poly([(x,f-74),(x+4,f-h),(x+20,f-h+6),(x+18,f-74)],(88,82,74) if x == 1074 else (24,22,24)); p.line([(x+4,f-h),(x+20,f-h+6)],(170,96,52),2.4,.3)
    for i in range(12): x = r.uniform(1040,1176); y = f+r.uniform(-2,18); p.poly([(x,y),(x+r.uniform(10,24),y-4),(x+r.uniform(10,20),y+4)],(28,26,28) if i%4 else (104,98,88))
    p.put(wall); glow(wall,1080,f-96,46,30,(60,28,12),.7,.2)
    # Her coat by the door.
    p = Prop(2140,360,2290,f+4,194); p.beam((2210,372),(2210,f-6),8,DARK); p.beam((2176,f-5),(2246,f-5),8,DARK); p.line([(2182,392),(2196,378),(2224,378),(2238,392)],LIT,4.,0)
    L,M = (86,92,102),(60,66,78)
    for k,(c,g) in enumerate(((INK,4),(L,0))):
        p.poly([(2196-g,386-g),(2226+g,386-g),(2252+g,404),(2256+g,470),(2262+g,600+g),(2162-g,600+g),(2168-g,470),(2172-g,404)],c)
        p.poly([(2174-g,402),(2160-g,430),(2150-g,540+g),(2168+g,544+g),(2180,450)],c if k == 0 else M); p.poly([(2250+g,402),(2264+g,430),(2272+g,540+g),(2254-g,544+g),(2246,450)],c if k == 0 else M)
    p.poly([(2198,386),(2212,440),(2226,386)],INK); p.line([(2196,386),(2206,430),(2212,446),(2218,430),(2228,386)],PALE,2.6,.05); p.line([(2212,446),(2212,600)],INK,3.,.05); p.line([(2180,450),(2170,590)],INK,2.4,.2); p.line([(2246,450),(2254,590)],INK,2.4,.2)
    p.box(2226,500,2248,504,INK); p.box(2230,452,2246,464,(150,150,140)); p.put(wall,1.,1.5,shade=.45)

def control(wall, s):
    f = wall.floor; glow(wall,1550,450,360,200,(16,21,36),.95)
    # Two tape machines. The left one stopped in the middle of a reel.
    p = Prop(1210,f-360,1600,f+6,201)
    p.rect(1226,f-340,1396,f-3,MID,LIT); p.sweep([(1226,f-340),(1396,f-340),(1396,f-3),(1226,f-3)],FACE,10,6.); p.box(1238,f-328,1384,f-150,(9,11,17))
    for (x,y,k) in ((1274,f-284,.95),(1348,f-284,.55)):
        p.oval(x,y,33,33,LIT); p.oval(x,y,30,30,(20,25,36)); p.oval(x,y,29*k,29*k,(66,50,42))
        for t in (0.4,2.5,4.6): p.oval(x+17*np.cos(t),y+17*np.sin(t),6.5,6.5,INK)
        p.oval(x,y,5,5,PALE)
    p.line([(1246,f-268),(1284,f-196),(1338,f-196),(1376,f-268)],(120,88,66),2.6,0); p.rect(1290,f-208,1332,f-182,FACE,PALE)
    for i in range(6): p.oval(1246+i*26,f-164,4,4,[(150,60,46),LIT,LIT,(70,130,96),LIT,LIT][i])
    p.rect(1240,f-138,1382,f-20,DARK,FACE); p.line([(1250,f-80),(1372,f-80)],INK,2.4)
    # The right one was opened in a hurry.
    p.rect(1420,f-300,1560,f-3,(24,30,45),FACE); p.box(1432,f-288,1548,f-130,(6,7,11)); p.oval(1470,f-236,30,30,FACE); p.oval(1470,f-236,27,27,(12,14,21)); p.oval(1470,f-236,5,5,LIT)
    p.poly([(1560,f-292),(1596,f-276),(1596,f-122),(1560,f-134)],INK); p.poly([(1562,f-288),(1592,f-273),(1592,f-127),(1562,f-138)],MID); q = np.linspace(0,1,40)
    p.line([(1470+70*t+16*np.sin(t*19),f-206+212*t+10*np.cos(t*15)) for t in q],(132,98,74),2.4,.02); p.put(wall)
    # Boxes of film, one slot empty in the dust.
    p = Prop(1620,f-330,1900,f+4,202); p.rect(1640,f-316,1880,f-3,DARK,LIT); n = 0
    for k in range(4):
        y = f-240+k*77; p.box(1646,y-70,1874,y,(8,9,14)); p.line([(1644,y+3),(1876,y+3)],FACE,4.,.03)
        for i in range(9):
            x = 1650+i*25; n += 1
            if k == 1 and i == 5: p.line([(x-2,y-60),(x-2,y-2),(x+22,y-2),(x+22,y-60)],(150,112,74),1.8,.15); continue
            if p.r.random() < .1: continue
            h = 56+p.r.uniform(-3,3); c = [(46,54,72),(56,50,52),(38,48,62)][n%3]; p.box(x,y-h,x+21,y-1,c); p.box(x+4,y-h+10,x+17,y-h+24,(124,120,108)); p.line([(x,y-h),(x+21,y-h)],LIT,1.5,.1)
    text(p,1782,f-161,"03",13,(170,128,82),.05); p.put(wall)

def escape(wall, s):
    f = wall.floor; r = np.random.default_rng(6)
    glow(wall,330,430,420,260,(16,20,34),1.)
    # Rock of the tunnel mouth.
    p = Prop(0,90,700,330,211); p.poly([(0,90),(700,90),(690,150),(610,170),(560,214),(440,206),(360,250),(220,236),(150,290),(0,300)],(11,13,20)); p.line([(0,300),(150,290),(220,236),(360,250),(440,206),(560,214),(610,170),(690,150)],FACE,4.,.25); p.put(wall,1.,3.)
    # The truck they loaded and never drove.
    p = Prop(40,300,660,f-54,212); B,E = (40,47,56),(112,126,140)
    cover = [(80,430),(98,352),(140,336),(360,336),(384,352),(390,430)]; p.poly([(a+(a-235)*.02,b-4) for a,b in cover],INK); p.poly(cover,(48,54,60)); p.sweep(cover,(64,72,80),14,8.)
    for x in (152,232,312): p.line([(x-6,342),(x,428)],INK,3.4,.05)
    p.line(cover[:5],E,2.6,.15); p.rect(70,432,396,520,B,E); p.sweep([(70,432),(396,432),(396,520),(70,520)],(54,62,74),10)
    for x in (150,230,310): p.line([(x,436),(x,518)],INK,3.,0)
    cab = [(410,520),(410,372),(424,360),(496,360),(520,430),(590,444),(602,470),(602,560),(410,560)]; p.poly([(a+(4 if a>450 else -3),b+(-4 if b<500 else 4)) for a,b in cab],INK); p.poly(cab,B); p.sweep(cab,(56,64,76),10); p.line(cab[1:7],E,2.6,.12)
    p.poly([(430,376),(490,376),(508,428),(430,428)],INK); p.line([(442,420),(476,380)],LIT,2.6,.15); p.line([(412,440),(412,556)],INK,3.,0); p.box(424,462,446,468,LIT); p.oval(594,492,12,14,INK); p.oval(594,492,8,10,(104,108,104)); p.rect(596,540,622,556,DARK,LIT)
    p.box(66,520,600,548,INK); p.box(84,528,410,542,DARK)
    for x in (150,256,530):
        y = f-134; p.oval(x,y,62,62,INK); p.oval(x,y,56,56,(22,25,33)); p.ring(x,y,57,57,LIT,2.4,.25,3.,5.9); p.oval(x,y,27,27,INK); p.oval(x,y,23,23,FACE); p.oval(x,y,7,7,INK)
        for t in np.linspace(0,6.28,7)[:-1]: p.oval(x+15*np.cos(t),y+15*np.sin(t),2.4,2.4,INK)
    p.box(60,548,600,600,(10,12,17)); p.line([(76,548),(440,548)],FACE,2.,.2)
    for x in (150,256,530): p.ring(x,f-134,66,66,(10,12,17),8.,0,3.14,6.28)
    p.y0 += 70; p.put(wall)
    # Flat tyre, a dropped box of flares.
    p = Prop(420,f-52,660,f+34,213); p.rect(600,f-34,652,f-6,(66,40,38),(140,84,70)); p.line([(600,f-22),(652,f-22)],INK,2.,0)
    for i,(x,y,t) in enumerate(((560,f+8,.2),(584,f+16,-.3),(540,f+20,.05))): p.beam((x,y),(x+34*np.cos(t),y+34*np.sin(t)),6,(112,52,44),(170,96,76))
    p.put(wall)

def safe(wall, s):
    # Under the office desk. The lamp is drawn by the game.
    left = 1180
    def box(x0,y0,x1,y1,c):
        L = lambda x: round(left+(x-430)*s); T = lambda y: round(wall.floor+(y-752)*s)
        wall.p[T(y0):T(y1),L(x0):L(x1)] = np.array(c)*(1+.07*wall.dry[T(y0):T(y1),L(x0):L(x1)])[...,None]
    box(764,590,876,724,(16,19,29)); box(769,595,871,719,(47,57,80)); box(774,600,866,714,(22,26,39))
    cx,cy = left+(820-430)*s, wall.floor+(655-752)*s
    y,x = np.mgrid[0:wall.p.shape[0],0:wall.w]; d = np.hypot(x-cx,y-cy)
    wall.p[d<13] = (77,91,123); wall.p[d<10.5] = (27,33,48)
    wall.p[(np.abs((x-cx)+(y-cy))<2)&(d<9)&(x>=cx)] = (150,164,196)
