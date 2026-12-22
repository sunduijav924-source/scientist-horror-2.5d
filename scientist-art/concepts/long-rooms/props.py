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
    p.oval(X(.5),Y(.87),6,6,(206,160,98))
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

def lamp(wall, x, top, y, tilt=.0):
    """One bulb left over the painting."""
    p = Prop(x-90,top,x+90,y+40,81); p.line([(x-tilt*60,top),(x,y-22)],INK,3.,0); p.line([(x-tilt*60+1,top),(x+1,y-22)],MID,1.2,.2)
    c,s = np.cos(tilt),np.sin(tilt); R = lambda a,b: (x+a*c-b*s,y+a*s+b*c)
    p.poly([R(-46,12),R(-14,-20),R(14,-20),R(46,12)],INK); p.line([R(-44,10),R(-13,-18),R(13,-18)],LIT,2.); p.poly([R(-40,12),R(40,12),R(30,17),R(-30,17)],(214,176,118)); p.put(wall,1.)

def canteen(wall, s):
    f = wall.floor
    glow(wall,1555,470,300,200,(46,36,24),.62)
    mural(wall,1262,392,1822,650); glow(wall,1535,480,250,150,(74,54,32),.62,.12); lamp(wall,1500,150,352,.16)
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
    n = blur(p.r.normal(size=(p.im.size[1],p.im.size[0])),(16,10)); n = n/n.std(); keep = (np.asarray(m)/255.)*((n > -1.2+worn*1.6)|(worn < .1))
    p.im.paste(Image.new("RGBA",p.im.size,(*c,255)),(0,0),Image.fromarray((keep*255).astype(np.uint8))); p.d = ImageDraw.Draw(p.im)

def stairs(wall, s):
    f = wall.floor
    glow(wall,930,430,330,210,(16,22,38),.8); glow(wall,1420,460,200,200,(14,20,34),.7)
    # The depth, painted a man's height tall. The one number everybody here looked at.
    p = Prop(640,300,1010,620,101); text(p,650,300,"−2",236,(58,74,108),.12); p.line([(668,585),(960,585)],(58,74,108),7.,.2); p.put(wall,.9,2.5,shade=.4)

def ward(wall, s):
    f = wall.floor; T = (.95,1.02,1.12)
    # The dead tube hangs by one hook.
    p = Prop(1500,120,1900,350,111); p.poly([(1512,122),(1880,122),(1884,262),(1800,246),(1700,268),(1600,240),(1518,262)],(9,9,10)); p.beam((1592,120),(1596,212),5,INK,DARK); p.beam((1598,214),(1816,318),20,DARK,FACE); p.line([(1604,228),(1804,324)],(60,78,104),6.,.12); p.line([(1812,124),(1830,170),(1816,214),(1838,250)],INK,3.,0); p.put(wall,1.,2.,1.,(.9,1.02,1.15),shade=0.)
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
    p.line([(1230,172),(1236,330),(1228,470)],INK,4.,0); p.line([(1232,172),(1238,330),(1230,470)],MID,1.6,.2); p.rect(1220,468,1240,508,(66,44,40),(130,86,72)); p.put(wall,1.,1.5,1.,T)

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
    p = Prop(790,f-226,850,f-176,172); p.poly([(806,f-196),(818,f-210),(832,f-202),(830,f-188),(812,f-186)],(196,146,88)); p.line([(806,f-196),(818,f-210),(832,f-202)],(246,214,160),2.,0); p.put(wall); glow(wall,819,f-198,42,34,(74,50,26),.9,.1)

def office(wall, s):
    safe(wall,s); f = wall.floor
    glow(wall,700,480,420,190,(17,22,36),.95)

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
