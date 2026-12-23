"""Two new rooms and two close views, painted with the helpers of ../long-rooms (Claude, 2026-12-24).
chrono: four regulators on one beam. chamber: the hall where people were put into the field, before and
after the accident. Trial art. Usage: python3 build.py [chrono chamber_after chamber_before chrono_close deck bob reel]"""
import sys, pathlib
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"long-rooms"))
import numpy as np
from PIL import Image
from build_rooms import Wall, H, ROOT, OUT
from props import Prop, glow, text, INK, DARK, MID, FACE, LIT, PALE
from devices import dial, arc, WARM, EMBER, COPPER, COPPER_LIT, PAPER
CLOSE = ROOT/"rooms/close"
F = 742

def door(wall, left, flip=False): wall.put("stairs",330,700,left,flip=flip,dim=.92)

def case(wall, x, seed, master=False):
    """A regulator: clock above, a tall glass front, and room for a pendulum the game draws."""
    w,top = (118 if master else 104),(262 if master else 292); b = F-26
    p = Prop(x-w-30,top-40,x+w+30,F+10,seed)
    p.poly([(x-w-8,b+22),(x+w+8,b+22),(x+w+4,b-6),(x-w-4,b-6)],INK); p.box(x-w-3,b-2,x+w+3,b+17,MID)
    p.rect(x-w,top,x+w,b,MID,LIT,4.); p.sweep([(x-w,top),(x+w,top),(x+w,b),(x-w,b)],FACE,16,7.)
    p.box(x-w+16,top+128,x+w-16,b-18,INK); p.box(x-w+20,top+132,x+w-20,b-22,(10,14,23))
    p.sweep([(x-w+20,top+132),(x+w-20,top+132),(x+w-20,b-22),(x-w+20,b-22)],(17,24,39),9,9.)
    p.poly([(x-w-6,top+2),(x-w+30,top-26),(x+w-30,top-26),(x+w+6,top+2)],INK); p.poly([(x-w+2,top-2),(x-w+32,top-22),(x+w-32,top-22),(x+w-2,top-2)],FACE)
    p.line([(x-w+32,top-23),(x+w-32,top-23)],PALE,2.4,.2)
    # The arc the bob is read against.
    p.line(arc(x,top+118,300-60,300-60,np.pi*.40,np.pi*.60,20),EMBER if master else LIT,2.2,.05)
    dial(p,x,top+62,50 if master else 44,2,17 if master else [9,31,48][seed%3])
    p.line([(x-w,b-2),(x-w,top)],PALE if master else LIT,2.6,.2); p.put(wall,1.,1.2,shade=.42)

def chrono():
    wall = Wall(2620,F,401,(24,33,54),glow=[(660,430,330,.35),(1440,360,420,.14)],ceiling=190)
    door(wall,0); door(wall,2620-315)
    # One beam carries all four, so each of them feels the others.
    p = Prop(470,196,1960,262,402); p.beam((486,228),(1944,232),30,MID,PALE); p.sweep([(486,212),(1944,216),(1944,246),(486,242)],FACE,34,5.)
    for x in (520,850,1230,1610,1910): p.box(x-9,206,x+9,254,INK); p.box(x-6,209,x+6,251,FACE); p.oval(x,220,3,3,PALE); p.oval(x,240,3,3,PALE)
    p.put(wall,1.,1.3,shade=.5)
    for x in (520,1910):
        p = Prop(x-24,0,x+24,214,403+x); p.beam((x,-10),(x,212),10,DARK,FACE); p.put(wall,1.,1.5,shade=.5)
    glow(wall,660,470,210,300,(58,42,24),.75,.35)
    case(wall,660,410,True)
    for i,x in enumerate((1040,1420,1800)): case(wall,x,411+i)
    p = Prop(560,150,760,214,420); p.rect(588,160,732,196,DARK,LIT); text(p,606,166,"ЭХ ЦАГ",22,WARM,.04); p.put(wall,1.,1.,shade=.2)
    # The board that will only speak when they agree.
    p = Prop(2050,330,2290,520,421); p.rect(2070,350,2270,496,MID,LIT); p.sweep([(2070,350),(2270,350),(2270,496),(2070,496)],FACE,9,6.); p.box(2086,366,2254,440,INK); p.box(2090,370,2250,436,(19,14,12))
    text(p,2118,456,"КАМЕР 03",22,PALE,.05); p.line([(2170,498),(2170,560),(2150,600),(2150,F-4)],INK,7.,0); p.line([(2169,498),(2169,560),(2149,600),(2149,F-4)],FACE,2.4,.2); p.put(wall,1.,1.2,shade=.4)
    # Weights nobody hung back.
    p = Prop(840,F-70,990,F+14,422)
    for x,r in ((868,16),(906,22),(956,28)): p.oval(x,F-r,r+3,r+2,INK); p.oval(x,F-r,r,r-1,COPPER); p.ring(x,F-r,r-3,r-4,COPPER_LIT,2.4,.2,3.0,5.2)
    p.put(wall,1.,1.2,shade=.5)
    wall.save("chrono")

def ring(wall, x, seed, alive, broken=False):
    """A standing ring, big enough for a man, on a stepped base with its console."""
    r = 176; c = (x,F-r-26)
    p = Prop(x-r-70,F-2*r-80,x+r+150,F+14,seed)
    p.poly([(x-170,F+2),(x+170,F+2),(x+140,F-34),(x-140,F-34)],INK); p.poly([(x-164,F-2),(x+164,F-2),(x+136,F-30),(x-136,F-30)],MID); p.line([(x-136,F-31),(x+136,F-31)],PALE,2.6,.2)
    a0,a1 = (-.35,np.pi*1.62) if broken else (0,2*np.pi)
    p.poly(arc(*c,r+6,r+6,a0,a1,70)+arc(*c,r-40,r-40,a1,a0,70),INK); p.poly(arc(*c,r+1,r+1,a0,a1,70)+arc(*c,r-35,r-35,a1,a0,70),FACE)
    for t in np.arange(a0+.13,a1-.05,.262): p.poly(arc(*c,r+5,r+5,t-.075,t+.075,5)+arc(*c,r-39,r-39,t+.075,t-.075,5),INK); p.poly(arc(*c,r+2,r+2,t-.058,t+.058,5)+arc(*c,r-36,r-36,t+.058,t-.058,5),COPPER); p.line(arc(*c,r,r,t-.05,t+.05,4),COPPER_LIT,3.,0)
    p.line(arc(*c,r+2,r+2,max(a0,3.2),min(a1,5.6),30),PALE,3.,.15)
    if broken:
        for t,d in ((5.35,34),(5.65,58)): q = (x+(r+d)*np.cos(t),c[1]+(r+d)*np.sin(t)+50); p.poly([(q[0]-30,q[1]-16),(q[0]+24,q[1]-22),(q[0]+30,q[1]+12),(q[0]-22,q[1]+20)],INK); p.poly([(q[0]-25,q[1]-12),(q[0]+20,q[1]-17),(q[0]+25,q[1]+9),(q[0]-18,q[1]+15)],COPPER)
    u = x+r+66; p.poly([(u-44,F-2),(u+44,F-2),(u+38,F-116),(u-38,F-104)],INK); p.poly([(u-39,F-4),(u+39,F-4),(u+33,F-110),(u-33,F-99)],MID); p.sweep([(u-39,F-4),(u+39,F-4),(u+33,F-110),(u-33,F-99)],FACE,8)
    p.poly([(u-46,F-100),(u+44,F-116),(u+48,F-132),(u-50,F-114)],INK); p.poly([(u-42,F-103),(u+41,F-118),(u+44,F-129),(u-45,F-112)],LIT)
    p.oval(u,F-74,17,17,INK); p.oval(u,F-74,13,13,(150,106,52) if alive else (22,24,30))
    if alive: p.oval(u-3,F-78,6,6,(238,200,134))
    p.line([(u-38,F-30),(x+130,F-16)],INK,9.,0); p.line([(u-38,F-31),(x+130,F-17)],COPPER,4.,0); p.put(wall,1.,1.3,shade=.4)
    if alive: glow(wall,*c,150,150,(74,54,28),.62,.4); glow(wall,u,F-76,54,54,(92,62,26),.8,.1)

def chamber(past):
    tint = (42,40,45) if past else (22,32,54)
    wall = Wall(2700,F,431,tint,glow=[(1660,300,430,.5 if past else .1),(560,420,360,.2)],ceiling=150)
    door(wall,0)
    # A gallery window: they stood behind glass and wrote.
    p = Prop(1000,130,2250,372,433); p.rect(1030,166,2220,330,DARK,LIT,5.)
    for i in range(6):
        a,b = 1042+i*197,1042+i*197+184; p.box(a,178,b,318,(66,56,44) if past else (12,17,28)); p.sweep([(a,178),(b,178),(b,318),(a,318)],(104,86,62) if past else (24,34,54),7,9.)
        if past and i in (1,2,4): # silhouettes at the glass
            h = a+[0,70,118,0,60][i] if i < 5 else a; p.poly([(h-38,318),(h-32,266),(h-13,254),(h+13,254),(h+32,266),(h+38,318)],(18,17,20)); p.oval(h,236,15,18,(18,17,20))
        if not past and i in (0,2,3,5):
            q = [(a+20+i*9,180),(a+90,232),(a+60+i*7,316)]; p.line(q,PALE,2.4,.1); p.line([(a+90,232),(b-8,250)],LIT,2.,.1); p.poly([(a+90,232),(a+130,196),(a+150,262)],(5,6,10))
    p.line([(1030,338),(2220,338)],PALE,3.,.2); p.put(wall,1.,1.2,shade=.2 if past else .5)
    if past: glow(wall,1625,250,640,120,(52,38,20),.8,.3)
    ring(wall,590,441,True); ring(wall,1960,442,False,broken=False)
    # Valves in a glass case: whole then, splinters now.
    p = Prop(890,F-330,1110,F+12,443); p.rect(912,F-300,1088,F-4,MID,LIT,4.); p.sweep([(912,F-300),(1088,F-300),(1088,F-4),(912,F-4)],FACE,10); p.box(926,F-286,1074,F-130,INK); p.box(930,F-282,1070,F-134,(40,34,28) if past else (12,16,25))
    for i,x in enumerate((956,1000,1044)):
        if past: p.poly([(x-13,F-160),(x-13,F-220),(x-8,F-240),(x+8,F-240),(x+13,F-220),(x+13,F-160)],(96,92,84)); p.line([(x-9,F-168),(x-9,F-222)],PAPER,3.,.1); p.oval(x,F-196,5,9,(226,168,92)); p.box(x-11,F-160,x+11,F-146,COPPER)
        else: p.box(x-11,F-160,x+11,F-146,COPPER); p.poly([(x-10,F-160),(x-6,F-178-i*5),(x+1,F-164),(x+8,F-172+i*4),(x+10,F-160)],LIT)
    p.line([(926,F-134),(1074,F-134)],PALE,2.4,.1)
    for i,n in enumerate(("3","5","7")): p.box(944+i*44,F-126,970+i*44,F-102,PAPER); text(p,951+i*44,F-126,n,18,INK,0.)
    for y in (F-84,F-46): p.line([(924,y),(1076,y)],INK,3.,0); p.box(990,y+8,1010,y+13,LIT)
    if not past:
        p.line([(930,F-282),(990,F-220),(1070,F-250)],PALE,2.4,.05); p.line([(990,F-220),(965,F-140)],PALE,2.,.05)
        for i in range(12): x = 900+i*17; p.poly([(x,F+2),(x+5,F-7-(i*5)%9),(x+11,F+3)],LIT if i%3 else PALE)
    p.put(wall,1.,1.2,shade=.28 if past else .5)
    if past: glow(wall,1000,F-200,110,90,(80,54,24),.8,.15)
    # The crossing. A steel bridge then, a pit now.
    if past:
        p = Prop(1210,F-140,1530,F+76,445)
        for x in range(1236,1520,56): p.beam((x,F-96),(x,F),6,MID)
        p.beam((1226,F-96),(1514,F-96),8,FACE,PALE); p.beam((1226,F-50),(1514,F-50),5,MID)
        p.box(1216,F-3,1524,F+18,INK); p.box(1220,F,1520,F+12,LIT)
        for x in range(1226,1516,17): p.line([(x,F+2),(x+9,F+11)],INK,3.,0)
        p.put(wall,1.,1.1,shade=.25)
    else:
        p = Prop(1180,F-70,1560,H,446); p.poly([(1222,F-12),(1250,F+8),(1240,H),(1512,H),(1498,F+20),(1524,F-10),(1470,F-2),(1400,F+7),(1330,F-4),(1280,F+6)],(3,4,7))
        for q in ([(1196,F-8),(1262,F-3),(1282,F+34),(1238,F+18)],[(1544,F-8),(1490,F-4),(1466,F+40),(1508,F+22)]): p.poly([(a+3,b+4) for a,b in q],INK); p.poly(q,FACE); p.line(q[:3],PALE,2.6,.15)
        for a,b in (((1230,F-60),(1290,F+28)),((1512,F-66),(1478,F+20))): p.beam(a,b,7,MID)
        for i,x in enumerate((1262,1300,1450,1482)): p.line([(x,F-4),(x+8-i*5,F+30+i*6),(x+2,F+62)],COPPER if i%2 else INK,3.,0)
        p.put(wall,1.,1.6,shade=.3); 
        for x in (1300,1386,1450): glow(wall,x,F+66,70,30,(13,22,42),.6,.3)
    # The chair stood under the lamp, between the two rings.
    p = Prop(1590,F-240,1790,F+14,447); lean = 0 if past else 1
    if past:
        p.rect(1650,F-206,1716,F-96,MID,LIT); p.sweep([(1650,F-206),(1716,F-206),(1716,F-96),(1650,F-96)],FACE,7); p.rect(1636,F-98,1746,F-76,FACE,PALE); p.beam((1650,F-74),(1646,F-3),9,MID); p.beam((1734,F-74),(1738,F-3),9,MID); p.beam((1700,F-134),(1750,F-134),8,MID,PALE)
        for y in (F-182,F-138): p.line([(1648,y),(1718,y+4)],(96,58,42),7.,.0)
        p.line([(1722,F-130),(1726,F-112)],(96,58,42),6.,0)
    else:
        p.poly([(1606,F-4),(1622,F-54),(1734,F-46),(1728,F-4)],INK); p.poly([(1612,F-8),(1626,F-48),(1728,F-42),(1722,F-8)],MID); p.beam((1726,F-44),(1770,F-96),16,FACE,PALE); p.beam((1640,F-50),(1628,F-112),8,MID); p.beam((1690,F-48),(1694,F-116),8,MID)
        for q in ([(1650,F-46),(1660,F-16),(1684,F-6)],[(1712,F-40),(1748,F-20),(1764,F-3)]): p.line(q,(84,50,38),6.,0)
    p.put(wall,1.,1.2,shade=.3 if past else .5)
    p = Prop(1570,0,1800,190,448); p.line([(1684,0),(1684,98)] if past else [(1684,0),(1690,60),(1672,104)],INK,5.,0); q = [(1630,146),(1652,104),(1716,104),(1738,146)]; q = q if past else [(1624,132),(1660,98),(1718,120),(1722,166)]; p.poly([(a+np.sign(a-1684)*4,b) for a,b in q],INK); p.poly(q,MID); p.line([q[0],q[3]],(255,214,142) if past else LIT,6.,0); p.put(wall,1.,1.1,shade=.2)
    if past:
        yy,xx = np.mgrid[0:H,0:wall.w]; cone = np.clip(1.15-np.abs(xx-1684)/(54+np.clip(yy-140,0,None)*.42),0,1)*np.clip((yy-130)/40,0,1)*np.clip(1.1-(yy-140)/760,0,1); wall.p += (cone*np.clip(.55+.4*wall.dry,0,1.3))[...,None]*np.array((70,52,28))*.8
    # Lead shutter: down before the test, blown out after it.
    x0,x1 = 2380,2640
    p = Prop(x0-50,F-390,x1+44,F+16,449); p.rect(x0-22,F-366,x1+22,F-2,MID,LIT,5.); p.box(x0,F-344,x1,F,INK)
    if past:
        for i in range(7): y = F-342+i*49; p.box(x0+3,y,x1-3,y+44,FACE); p.line([(x0+3,y+1),(x1-3,y+1)],LIT,3.,.1); p.line([(x0+3,y+43),(x1-3,y+43)],INK,3.,0)
        for i in range(8): p.poly([(x0+4+i*32,F-20),(x0+22+i*32,F-20),(x0+8+i*32,F-3),(x0-10+i*32 if i else x0+3,F-3)],WARM)
        p.oval((x0+x1)/2,F-354,8,8,(196,66,46))
    else:
        p.box(x0+3,F-341,x1-3,F,(4,6,10)); p.poly([(x0+3,F-341),(x1-3,F-341),(x1-3,F-268),(x1-70,F-292),(x1-122,F-252),(x0+72,F-286),(x0+3,F-244)],FACE); p.line([(x0+3,F-244),(x0+72,F-286),(x1-122,F-252),(x1-70,F-292),(x1-3,F-268)],PALE,3.4,.08)
        p.poly([(x0+3,F),(x0+3,F-88),(x0+34,F-52),(x0+52,F)],FACE); p.line([(x0+3,F-88),(x0+34,F-52),(x0+52,F)],PALE,2.6,.1)
    p.put(wall,1.,1.3,shade=.3 if past else .45)
    if not past:
        glow(wall,2510,F-120,110,170,(20,32,58),.9,.4)
        # What the blast let go of, and time did not let fall.
        p = Prop(1560,380,2330,F-150,450); r = np.random.default_rng(8)
        for i in range(30):
            x,y,k = r.uniform(1590,2300),r.uniform(400,F-190),r.uniform(5,17); t = r.uniform(0,6.3); q = [(x+k*np.cos(t+a)*m,y+k*np.sin(t+a)*m) for a,m in ((0,1.),(1.7,.7),(3.1,1.1),(4.6,.6))]
            p.poly([(x+(a-x)*1.3,y+(b-y)*1.3) for a,b in q],INK); p.poly(q,(FACE,LIT,MID)[i%3]); p.line(q[:2],PALE,1.8,.0)
        p.put(wall,1.,1.,shade=.15)
    wall.save("chamber_before" if past else "chamber_after")

def bare(tint, seed, glows=()):
    """A close wall without floor or torn sides."""
    w = Wall(1860,2000,seed,tint,glows,60); return w

def keep(wall, name):
    y,x = np.mgrid[0:H,0:1860]; v = np.clip(1.25-((x-930)/1080.)**2-((y-423)/560.)**2,.12,1.)
    CLOSE.mkdir(parents=True,exist_ok=True); Image.fromarray(np.clip(wall.p*v[...,None],0,255).astype(np.uint8)).save(CLOSE/f"{name}.webp",quality=93,method=6)

def chrono_close():
    """Four glass bays. The game draws the rods, the bobs and the light on them."""
    wall = bare((26,35,57),461,[(330,420,300,.35)])
    for i,x in enumerate((330,750,1150,1550)):
        w = 168; p = Prop(x-w-24,60,x+w+24,790,470+i)
        p.rect(x-w,96,x+w,764,MID,PALE if i == 0 else LIT,6.); p.sweep([(x-w,96),(x+w,96),(x+w,764),(x-w,764)],FACE,22,9.)
        p.box(x-w+24,122,x+w-24,738,INK); p.box(x-w+30,128,x+w-30,732,(12,15,24)); p.sweep([(x-w+30,128),(x+w-30,128),(x+w-30,732),(x-w+30,732)],(18,25,41),12,14.)
        a = arc(x,150,520,520,np.pi*.42,np.pi*.58,30); p.line(a,WARM if i == 0 else LIT,3.,.03)
        for t in np.linspace(np.pi*.42,np.pi*.58,9): p.line([(x+520*np.cos(t),150+520*np.sin(t)),(x+538*np.cos(t),150+538*np.sin(t))],PAPER,2.6,0)
        for sx in (-1,1):
            for sy in (112,748): p.oval(x+sx*(w-12),sy,6,6,INK); p.oval(x+sx*(w-12),sy,4,4,PALE)
        p.put(wall,1.,1.3,shade=.3)
    p = Prop(60,20,1800,112,480); p.beam((80,64),(1780,66),46,MID,PALE); p.sweep([(80,42),(1780,44),(1780,88),(80,86)],FACE,50,7.)
    for x in (120,540,950,1350,1740): p.box(x-13,32,x+13,100,INK); p.box(x-9,36,x+9,96,FACE); p.oval(x,50,5,5,PALE); p.oval(x,82,5,5,PALE)
    p.put(wall,1.,1.3,shade=.3); glow(wall,330,430,200,340,(60,43,23),.7,.3); keep(wall,"chrono")

def deck():
    """The recorder of Camera 03. The reels turn over it."""
    wall = bare((25,34,55),491,[(930,250,560,.3)])
    p = Prop(230,40,1630,810,492); p.rect(260,70,1600,786,MID,PALE,8.); p.sweep([(260,70),(1600,70),(1600,786),(260,786)],FACE,44,13.)
    p.rect(296,104,1564,492,DARK,LIT,5.); p.sweep([(296,104),(1564,104),(1564,492),(296,492)],(19,26,42),20,12.)
    for x in (530,1330): p.oval(x,292,182,182,INK); p.oval(x,292,174,174,(9,11,18)); p.ring(x,292,176,176,LIT,3.,.2)
    p.line([(530,474),(700,520),(846,520),(872,468),(988,468),(1014,520),(1160,520),(1330,474)],INK,9.,0); p.line([(530,474),(700,520),(846,520),(872,468),(988,468),(1014,520),(1160,520),(1330,474)],EMBER,4.,0)
    p.rect(858,410,1002,500,MID,PALE); p.box(884,452,976,482,INK); p.box(890,456,970,478,COPPER)
    for x in (700,1160): p.oval(x,512,17,17,INK); p.oval(x,512,13,13,LIT); p.oval(x-3,508,5,5,PALE)
    p.rect(620,556,1240,716,DARK,PALE,6.); p.box(640,574,1220,700,(14,11,10))
    for x in (380,470): p.rect(x-34,580,x+34,640,FACE,PALE); p.oval(x,676,8,8,EMBER)
    for i in range(3): p.oval(1340+i*78,622,30,30,INK); p.oval(1340+i*78,622,25,25,LIT); p.line([(1340+i*78,622),(1322+i*90,602)],INK,5.,0)
    text(p,1300,676,"КАМЕР 03",26,PALE,.05); p.put(wall,1.,1.4,shade=.3); keep(wall,"deck")

class Blank:
    """A sheet for one loose piece."""
    def __init__(self,w,h): self.w=w; self.p=np.zeros((h,w,3)); self.dry=np.random.default_rng(3).normal(size=(h,w))*.3
def loose(name, n, draw):
    p = Prop(0,0,n,n,500); draw(p); w = Blank(n,n); a = np.asarray(p.im.resize((n,n),Image.LANCZOS))[...,3]; p.put(w,1.,1.,shade=.25)
    m = a[...,None]/255.; rgb = np.where(m>.02,w.p/np.maximum(m,.02),0); CLOSE.mkdir(parents=True,exist_ok=True)
    Image.fromarray(np.dstack([np.clip(rgb,0,255),a]).astype(np.uint8),"RGBA").save(CLOSE/f"{name}.png")
def bob():
    def d(p):
        p.oval(80,80,74,74,INK); p.oval(80,80,69,69,COPPER); p.oval(76,76,58,58,(112,76,56)); p.ring(80,80,64,64,COPPER_LIT,4.,.1,2.8,5.3); p.ring(80,80,44,44,COPPER,3.,.1)
        for i in range(9): p.line([(38+i*8,112-i*3),(66+i*8,62-i*3)],COPPER_LIT,3.,.35)
        p.oval(80,80,13,13,INK); p.oval(80,80,9,9,WARM)
    loose("bob",160,d)
def reel():
    def d(p):
        p.oval(180,180,176,176,INK); p.oval(180,180,168,168,(58,42,34)); 
        for r in range(96,166,9): p.ring(180,180,r,r,(80,57,44) if r%2 else (42,31,27),3.,.2)
        p.oval(180,180,90,90,INK); p.oval(180,180,84,84,LIT); p.ring(180,180,80,80,PALE,4.,.15,2.8,5.4)
        for i in range(3): t = i*2.094+.5; x,y = 180+50*np.cos(t),180+50*np.sin(t); p.oval(x,y,23,23,INK)
        p.oval(180,180,16,16,INK); p.oval(180,180,10,10,PALE)
    loose("reel",360,d)
JOBS = {"chrono":chrono,"chamber_after":lambda:chamber(False),"chamber_before":lambda:chamber(True),"chrono_close":chrono_close,"deck":deck,"bob":bob,"reel":reel}
def go(n): JOBS[n]()
if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(4) as pool: pool.map(go,sys.argv[1:] or list(JOBS),chunksize=1)
