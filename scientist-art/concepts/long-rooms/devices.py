"""Apparatus of the time experiment (Claude, 2026-12-23). Each room shows one step of it:
stone, cold, pulse, ring, clocks that disagree, people, records. Drawn with the helpers of props.py."""
import numpy as np
from props import Prop, glow, text, INK, DARK, MID, FACE, LIT, PALE
WARM,EMBER,COPPER,COPPER_LIT,PAPER = (222,174,108),(128,94,62),(92,62,48),(168,116,80),(134,130,118)
arc = lambda x,y,rx,ry,a,b,n=30: [(x+rx*np.cos(t),y+ry*np.sin(t)) for t in np.linspace(a,b,n)]

def dial(p, x, y, r, hour, minute, face=PAPER, ticks=12):
    p.oval(x,y,r+4,r+4,INK); p.oval(x,y,r+1,r+1,LIT); p.oval(x,y,r-3,r-3,face)
    for i in range(ticks): a = i*2*np.pi/ticks; p.line([(x+(r-10)*np.cos(a),y+(r-10)*np.sin(a)),(x+(r-6)*np.cos(a),y+(r-6)*np.sin(a))],INK,2.,0)
    for v,k,w in ((hour/12,.45,4.),(minute/60,.72,2.6)): a = v*2*np.pi-np.pi/2; p.line([(x,y),(x+r*k*np.cos(a),y+r*k*np.sin(a))],INK,w,0)
    p.oval(x,y,3,3,INK)

def stairs(wall, s):
    """Two clocks, one inside the field and one outside. They were set together."""
    f = wall.floor
    p = Prop(1040,330,1360,f+6,301); p.rect(1060,350,1340,552,MID,LIT); p.sweep([(1060,350),(1340,350),(1340,552),(1060,552)],FACE,12,6.)
    dial(p,1132,430,52,9,12); dial(p,1268,430,52,2,38)
    for x,w in ((1088,"ГАДНА"),(1222,"ДОТОР")): p.box(x-4,500,x+92,530,INK); text(p,x+6,504,w,18,WARM,.02)
    p.line([(1184,430),(1216,430)],WARM,2.4,.1); p.oval(1200,374,6,6,(166,66,48))
    for i,x in enumerate((1150,1164,1178)): p.line([(x,554),(x,640),(x-40+i*4,690),(x-40+i*4,f-2)],INK,6.,0); p.line([(x-1,554),(x-1,640),(x-41+i*4,690),(x-41+i*4,f-2)],FACE,2.,.2)
    p.rect(1096,f-62,1180,f-3,DARK,FACE); p.oval(1118,f-36,8,8,INK); p.oval(1118,f-36,5,5,EMBER); p.put(wall,1.,1.5,shade=.5)
    # Field sensor: a loop of copper listening to the corridor.
    p = Prop(1400,360,1570,f+6,302); p.beam((1486,480),(1486,f-70),8,MID)
    for x in (1436,1486,1536): p.beam((1486,f-90),(x,f-3),6,DARK)
    p.ring(1486,432,48,48,INK,13.,0); p.ring(1486,432,48,48,COPPER,8.,0); p.ring(1486,432,51,51,COPPER_LIT,2.2,.1,2.6,5.4); p.ring(1486,432,30,30,FACE,3.,.05)
    p.oval(1486,432,7,7,INK); p.oval(1486,432,4.5,4.5,WARM); p.rect(1464,508,1508,548,MID,LIT); p.box(1470,514,1502,530,(12,14,20)); p.line([(1472,524),(1480,517),(1486,527),(1494,516),(1500,522)],WARM,1.6,0); p.put(wall,1.,1.4,shade=.5)
    glow(wall,1486,432,44,44,(60,42,22),.6,.1)

def ward(wall, s):
    """The recorder was still writing when he broke out."""
    f = wall.floor
    p = Prop(1590,f-160,1960,f+30,311)
    p.rect(1612,f-134,1742,f-68,MID,LIT); p.sweep([(1612,f-134),(1742,f-134),(1742,f-68),(1612,f-68)],FACE,8)
    p.oval(1644,f-104,21,21,INK); p.oval(1644,f-104,17,17,(20,34,38)); p.line([(1630,f-104),(1638,f-104),(1642,f-114),(1647,f-94),(1651,f-104),(1659,f-104)],(108,156,146),2.,0)
    for i in range(6): p.oval(1682+i%3*18,f-118+i//3*18,4,4,LIT if i != 4 else (160,62,48))
    p.rect(1600,f-64,1754,f-56,FACE,PALE); p.beam((1612,f-54),(1612,f-14),6,DARK); p.beam((1742,f-54),(1742,f-14),6,DARK); p.line([(1614,f-30),(1740,f-30)],FACE,4.,0)
    for x in (1612,1742): p.oval(x,f-7,8,8,INK); p.oval(x,f-7,4,4,LIT)
    strip = [(1744,f-92),(1776,f-84),(1786,f-40),(1800,f-4),(1846,f+6),(1880,f-2),(1942,f+12)]
    low = [(x-3,y+17) for x,y in strip]; p.poly([(a,b-3) for a,b in strip]+[(a,b+3) for a,b in low[::-1]],INK); p.poly(strip+low[::-1],PAPER)
    q = np.linspace(0,1,70); xs = np.interp(q*6,range(7),[a for a,_ in strip]); ys = np.interp(q*6,range(7),[b for _,b in strip])+8
    p.line(list(zip(xs,ys+np.sin(q*170)*(1.2+5.5*q**2))),(150,50,42),1.7,0)
    # Cap of electrodes, torn off its lead.
    p.poly(arc(1836,f-10,22,20,np.pi,2*np.pi,14),INK); p.poly(arc(1836,f-11,18,16,np.pi,2*np.pi,14),COPPER)
    for i in range(5): t = np.pi*(1.12+i*.19); p.oval(1836+16*np.cos(t),f-12+15*np.sin(t),3,3,PALE)
    p.line([(1822,f-14),(1800,f-34),(1770,f-30),(1744,f-78)],INK,3.,0); p.put(wall,1.,1.3,shade=.55)

def workshop(wall, s):
    """A piece of the ring, on the hoist. He was building it one segment at a time."""
    f = wall.floor; c = (1114,600)
    p = Prop(930,400,1300,570,321); a0,a1 = np.pi*1.19,np.pi*1.81
    p.poly(arc(*c,174,174,a0-.02,a1+.02)+arc(*c,116,116,a1+.03,a0-.03),INK); p.poly(arc(*c,169,169,a0,a1)+arc(*c,121,121,a1,a0),FACE)
    for t in np.linspace(a0+.13,a1-.13,8): p.poly(arc(*c,173,173,t-.055,t+.055,5)+arc(*c,117,117,t+.055,t-.055,5),INK); p.poly(arc(*c,171,171,t-.042,t+.042,5)+arc(*c,119,119,t+.042,t-.042,5),COPPER); p.line(arc(*c,169,169,t-.04,t+.04,4),COPPER_LIT,3.,0)
    p.line(arc(*c,168,168,a0,a1),PALE,2.4,.2); p.line(arc(*c,122,122,a0,a1),EMBER,2.4,.15)
    for t in (a0,a1):
        for k in (133,157): p.oval(c[0]+k*np.cos(t),c[1]+k*np.sin(t),4,4,COPPER_LIT)
    p.line([(1114,396),(1064,436)],LIT,3.4,0); p.line([(1114,396),(1166,436)],LIT,3.4,0); p.put(wall,1.,1.4,shade=.4)
    # Winder: the copper for the next segment.
    p = Prop(640,f-250,1010,f+10,322); p.rect(664,f-90,730,f-2,MID); p.rect(904,f-90,966,f-2,MID); p.rect(654,f-116,980,f-92,FACE,PALE)
    for x in (716,904): p.rect(x,f-218,x+14,f-120,MID,LIT)
    p.box(744,f-210,892,f-128,INK); p.box(748,f-206,888,f-132,COPPER)
    for i in range(20): p.line([(751+i*7,f-206),(753+i*7,f-132)],COPPER_LIT if i%3 else INK,2.,.12)
    for x in (738,890): p.rect(x,f-224,x+8,f-118,DARK,LIT)
    p.line([(918,f-172),(956,f-172),(956,f-206),(974,f-206)],LIT,5.,0); p.line([(884,f-196),(1000,f-96),(1004,f-30),(960,f-3)],COPPER_LIT,2.2,.05)
    p.rect(666,f-186,706,f-122,DARK,FACE); p.oval(686,f-164,11,11,PAPER); p.line([(686,f-164),(692,f-171)],INK,2.,0); p.put(wall,1.,1.3,shade=.5)
    # The drawing it is built from.
    p = Prop(1230,320,1392,540,323); q = [(1244,336),(1378,342),(1374,524),(1240,518)]; p.poly([(a+np.sign(a-1310)*3,b+np.sign(b-430)*3) for a,b in q],INK); p.poly(q,(40,60,92))
    w = (142,164,192); p.ring(1310,418,46,46,w,2.4,.04); p.ring(1310,418,33,33,w,1.6,.06); p.line([(1254,418),(1366,418)],w,1.2,.2); p.line([(1310,358),(1310,478)],w,1.2,.2); p.oval(1310,418,6,6,WARM)
    for i in range(12): t = i*np.pi/6; p.line([(1310+33*np.cos(t),418+33*np.sin(t)),(1310+46*np.cos(t),418+46*np.sin(t))],w,1.4,0)
    for i in range(3): p.line([(1256,488+i*9),(1300+i*14,489+i*9)],w,1.6,.15)
    p.line([(1332,384),(1362,362)],(176,66,52),3.,0); p.ring(1330,386,9,9,(176,66,52),2.4,0); p.put(wall,1.,1.2,shade=.4)

def power(wall, s):
    """Capacitors, a spark gap, a coil: all the current of the building, let go in one blow."""
    f = wall.floor; glow(wall,1480,470,400,220,(17,21,36),.95)
    p = Prop(1150,130,1600,f+12,331); p.rect(1180,f-26,1580,f-2,DARK,FACE)
    for i in range(4):
        x = 1200+i*94; p.rect(x,f-190,x+72,f-28,MID,LIT); p.sweep([(x,f-190),(x+72,f-190),(x+72,f-28),(x,f-28)],FACE,6); p.box(x+10,f-150,x+62,f-122,INK); p.box(x+13,f-147,x+59,f-125,PAPER if i != 2 else (24,22,22)); p.line([(x+18,f-136),(x+50,f-136)],INK,2.,.1)
        for k in range(5): p.oval(x+36,f-204-k*17,23-k*2,8,INK); p.oval(x+36,f-206-k*17,20-k*2,6,(86,74,70)); p.line(arc(x+36,f-206-k*17,19-k*2,5,np.pi*1.1,np.pi*1.8,8),PALE,1.6,.1)
        p.box(x+31,f-302,x+41,f-278,COPPER_LIT)
    p.line([(1290,f-24),(1288,f+6),(1310,f+10)],INK,6.,0)
    p.poly([(1386,f-192),(1398,f-150),(1392,f-100),(1410,f-60),(1382,f-80),(1378,f-140)],INK)   # one has burst
    p.beam((1212,f-306),(1580,f-306),12,COPPER,COPPER_LIT); p.beam((1232,f-312),(1232,132),9,MID); p.put(wall,.85,1.4,1.,(.86,.92,1.08),shade=.7)
    p = Prop(1560,f-370,1860,f+8,332)
    p.beam((1576,f-306),(1650,f-280),9,COPPER,COPPER_LIT)
    for x in (1670,1790):
        p.rect(x-32,f-40,x+32,f-2,DARK,FACE)
        for k in range(8): p.oval(x,f-52-k*21,17,10,INK); p.oval(x,f-54-k*21,14,7,(86,74,70))
        p.oval(x,f-262,47,47,INK); p.oval(x,f-262,43,43,COPPER); p.oval(x-10,f-274,23,20,(128,86,62)); p.oval(x-16,f-282,9,7,(206,158,112))
    p.poly([(1712,f-268),(1722,f-272),(1748,f-266),(1746,f-256),(1720,f-254)],INK); p.line([(1714,f-262),(1722,f-268),(1730,f-259),(1738,f-267),(1748,f-262)],WARM,3.,0); p.put(wall,.82,1.2,1.,(.88,.92,1.05),shade=.65)
    glow(wall,1731,f-262,80,70,(92,62,32),.8,.15)
    p = Prop(1840,f-300,2070,f+8,333); p.rect(1866,f-30,2042,f-2,DARK,FACE); p.box(1880,f-262,2030,f-32,INK); p.box(1884,f-258,2026,f-36,(58,42,38))
    for i in range(16): y = f-254+i*14; p.line([(1884,y),(1955,y+5),(2026,y)],COPPER_LIT if i%4 else COPPER,6.,.03); p.line([(1884,y+7),(1955,y+12),(2026,y+7)],INK,3.,0)
    p.rect(1872,f-276,2038,f-262,MID,PALE); p.line([(1836,f-262),(1866,f-268)],COPPER_LIT,6.,0); p.put(wall,.72,1.3,1.,(.84,.92,1.1),shade=.8)

def holding(wall, s):
    """They measured him after every run. The arm would not stop growing."""
    f = wall.floor; c = (124,140,166)
    p = Prop(1700,f-360,1896,f+6,341); p.poly([(1712,f-344),(1886,f-344),(1886,f-6),(1712,f-6)],(20,26,40)); p.line([(1886,f-344),(1712,f-344),(1712,f-6)],LIT,2.)
    for i in range(33): p.line([(1716,f-14-i*10),(1716+(20 if i%5 == 0 else 10),f-14-i*10)],c,1.8,.05)
    x = 1800; p.ring(x,f-284,20,25,c,2.6,.08)
    p.line([(x-8,f-259),(x-36,f-246),(x-34,f-150),(x-30,f-14)],c,2.8,.08); p.line([(x+8,f-259),(x+36,f-246),(x+30,f-150),(x+28,f-14)],c,2.8,.08); p.line([(x-5,f-14),(x,f-138),(x+5,f-14)],c,2.4,.08)
    for (dx,l,k) in ((46,112,c),(56,164,(150,122,88)),(68,222,(170,72,56))):
        p.line([(x+34,f-244),(x+dx,f-244+l*.5),(x+dx-6,f-244+l)],k,3.,.04)
        for q in (-6,0,6): p.line([(x+dx-6,f-244+l),(x+dx-6+q,f-232+l)],k,2.,0)
    for y,w,k in ((f-140,"12",c),(f-88,"15",(150,122,88)),(f-30,"17",(170,72,56))): text(p,1738,y,w,16,k,.02)
    p.put(wall,1.,1.1,shade=.3)
    # What he was asked, every hour: how long was that?
    p = Prop(1400,f-150,1560,f+4,342); p.rect(1430,f-62,1530,f-52,FACE,PALE); p.beam((1440,f-50),(1434,f-3),6,MID); p.beam((1520,f-50),(1526,f-3),6,MID)
    p.rect(1440,f-126,1504,f-65,(62,48,42),(134,100,74)); dial(p,1472,f-96,24,6,3)
    p.rect(1510,f-78,1528,f-65,DARK,FACE); p.oval(1519,f-82,5,4,(166,66,48)); p.line([(1504,f-74),(1510,f-72)],LIT,2.,0); p.put(wall,1.,1.2,shade=.4)

def morgue(wall, s):
    """A vessel in which nothing passes. And three seeds, planted in the same minute."""
    f = wall.floor; glow(wall,1190,520,330,170,(17,24,34),.9)
    p = Prop(930,360,1270,f+8,351); y = f-134
    for x in (990,1190): p.poly([(x-28,f-3),(x-18,y+50),(x+18,y+50),(x+28,f-3)],INK); p.poly([(x-22,f-6),(x-14,y+54),(x+14,y+54),(x+22,f-6)],MID)
    p.oval(966,y,30,66,INK); p.box(966,y-66,1216,y+66,INK); p.oval(1216,y,30,66,INK); p.oval(966,y,25,61,FACE); p.box(966,y-61,1216,y+61,MID); p.oval(1216,y,25,61,FACE)
    p.sweep([(966,y-61),(1216,y-61),(1216,y+61),(966,y+61)],FACE,14,7.); p.line([(966,y-60),(1216,y-60)],PALE,3.,.1)
    for x in (976,1204): p.box(x-7,y-66,x+7,y+66,INK); p.box(x-4,y-63,x+4,y+63,LIT)
    p.box(1002,y-38,1178,y+22,INK); p.box(1006,y-34,1174,y+18,(74,100,112)); p.sweep([(1006,y-34),(1174,y-34),(1174,y+18),(1006,y+18)],(138,164,172),26,9.)
    p.poly([(1070,y+4),(1068,y-14),(1074,y-16),(1076,y-6),(1077,y-24),(1083,y-24),(1084,y-7),(1087,y-23),(1093,y-21),(1092,y-4),(1098,y-14),(1103,y-10),(1094,y+10),(1078,y+12)],(16,22,30))   # wiped in the frost, from within
    p.line([(1086,y-66),(1086,y-120),(1120,y-150),(1120,y-190)],INK,13.,0); p.line([(1084,y-66),(1084,y-120),(1118,y-150),(1118,y-190)],FACE,6.,.05)
    p.oval(1040,y-82,14,14,INK); p.oval(1040,y-82,10,10,PAPER); p.line([(1040,y-82),(1033,y-88)],INK,2.,0); p.oval(1154,y-74,5,5,(98,150,140)); p.put(wall,1.,1.4,shade=.5)
    p = Prop(1286,f-230,1466,f+6,352); p.rect(1296,f-92,1456,f-82,FACE,PALE); p.beam((1306,f-80),(1300,f-3),7,MID); p.beam((1446,f-80),(1452,f-3),7,MID); p.line([(1306,f-34),(1448,f-34)],FACE,3.,0)
    for i,x in enumerate((1324,1376,1428)):
        p.box(x-21,f-186,x+21,f-93,INK); p.box(x-18,f-183,x+18,f-95,(38,56,62)); p.rect(x-20,f-194,x+20,f-184,MID,LIT); p.box(x-18,f-108,x+18,f-95,(34,26,24)); g = ((86,124,84),(86,124,84),(92,72,52))[i]
        if i == 0: p.line([(x,f-108),(x+1,f-116)],g,2.6,0); p.oval(x+4,f-118,4,2.5,g)
        if i == 1:
            p.line([(x,f-108),(x-1,f-172)],g,2.6,0)
            for k in range(5): p.oval(x+(8 if k%2 else -8),f-120-k*11,7,3.6,g)
        if i == 2: p.line([(x,f-108),(x-2,f-140),(x+9,f-160),(x+14,f-146)],g,2.4,0); p.line([(x-2,f-138),(x-12,f-126)],g,2.,0); p.oval(x-8,f-110,5,2,g); p.oval(x+8,f-110,4,2,g)
        p.line([(x-14,f-180),(x-14,f-112)],(122,146,152),2.,.15); p.box(x-9,f-78,x+9,f-64,PAPER); text(p,x-4,f-78,str(i),11,INK,0)
    p.put(wall,1.,1.1,shade=.35)

def vent(wall, s):
    """Cold for the ring."""
    f = wall.floor
    p = Prop(1200,f-330,1620,f+12,361)
    p.line([(1210,f-300),(1600,f-300)],INK,15.,0); p.line([(1210,f-303),(1600,f-303)],FACE,8.,.03); p.line([(1210,f-307),(1600,f-307)],LIT,2.,.2)
    for i,x in enumerate((1270,1378,1486)):
        h = 206; p.line([(x,f-h-20),(x,f-300)],INK,9.,0); p.line([(x-1,f-h-20),(x-1,f-300)],LIT,3.,.05); p.ring(x,f-h-40,13,6,COPPER_LIT,4.,0)
        p.oval(x,f-h+22,44,32,INK); p.box(x-44,f-h+22,x+44,f-16,INK); p.oval(x,f-h+22,40,28,FACE); p.box(x-40,f-h+22,x+40,f-20,FACE if i != 1 else MID); p.box(x-40,f-h+24,x-20,f-20,MID if i != 1 else DARK)
        p.line([(x+22,f-h+16),(x+22,f-26)],PALE,4.,.15); p.box(x-42,f-120,x+42,f-112,INK)
        for k in range(60): a = p.r.uniform(-38,38); h2 = p.r.uniform(6,30)+34*(abs(a)/38)**2; p.line([(x+a,f-22),(x+a+3,f-22-h2)],[(66,84,110),(84,104,130),(108,128,152)][k%3],2.6,.2)   # frost
        for q in (-30,30): p.beam((x+q,f-18),(x+q,f-2),7,DARK)
        text(p,x-20,f-160,"N₂",24,PAPER,.05)
    p.put(wall,1.,1.3,shade=.5)
    for i in range(26):
        r = np.random.default_rng(i+40); a = 1250+r.uniform(-60,270); y = f+r.uniform(2,24); wall.p[int(y):int(y)+2,int(a):int(a+r.uniform(12,44))] = np.array((78,92,108))*r.uniform(.5,1.)

def lift(wall, s):
    """The counter was set down beside the ore and left running."""
    f = wall.floor; p = Prop(552,f-196,660,f+6,371)
    for x in (570,606,642): p.beam((606,f-104),(x,f-3),6,DARK)
    p.rect(572,f-160,640,f-104,(64,58,44),(138,122,88)); p.oval(606,f-134,20,20,INK); p.oval(606,f-134,17,17,PAPER); p.line([(606,f-124),(619,f-140)],(166,54,42),2.6,0); p.line(arc(606,f-128,14,14,np.pi*1.15,np.pi*1.85,10),INK,1.8,0)
    p.line([(640,f-150),(652,f-168),(646,f-182)],INK,4.,0); p.beam((640,f-184),(658,f-176),9,LIT,PALE); p.put(wall,1.,1.2,shade=.35)

def rest(wall, s):
    """Where they argued it out: the loop on the board, and the first machine, small enough for a table."""
    f = wall.floor; glow(wall,1330,480,380,190,(17,22,36),.95); c = (142,152,156)
    p = Prop(884,330,1290,f+6,381); p.beam((930,560),(910,f-3),9,DARK); p.beam((1240,560),(1260,f-3),9,DARK); p.rect(900,350,1270,572,(22,34,36),(120,98,78),5.); p.sweep([(900,350),(1270,350),(1270,572),(900,572)],(34,48,50),16,9.)
    p.line([(926,470),(1240,470)],c,3.,.06); p.line([(1228,462),(1242,470),(1228,478)],c,3.,0)
    p.line(arc(1080,470,96,74,0,-np.pi,40),WARM,3.,.05); p.line([(976,454),(984,472),(996,458)],WARM,3.,0); p.oval(1176,470,6,6,WARM); p.oval(984,470,6,6,WARM); p.line(arc(1080,470,80,52,.1,np.pi-.1,40),c,2.2,.35)
    text(p,966,488,"t₁",24,c,.05); text(p,1164,488,"t₂",24,c,.05); text(p,1050,420,"Δt < 0",22,c,.05); text(p,918,364,"E = f(t)",20,c,.1); p.ring(1088,434,56,22,(172,72,56),2.4,.05); text(p,1150,366,"?",40,(172,72,56),.02)
    for i in range(3): p.line([(1180,540+i*8),(1236-i*12,540+i*8)],c,1.8,.2)
    p.rect(1010,574,1120,582,FACE,PALE); p.box(1030,567,1052,574,PAPER); p.put(wall,1.,1.2,shade=.35)
    # First model. The socket for the stone is empty.
    p = Prop(1320,f-300,1640,f+6,382); p.rect(1340,f-104,1620,f-92,FACE,PALE); p.beam((1356,f-90),(1350,f-3),9,MID); p.beam((1604,f-90),(1610,f-3),9,MID); p.line([(1356,f-32),(1604,f-32)],FACE,4.,0)
    p.rect(1412,f-128,1556,f-106,DARK,LIT); p.ring(1484,f-188,54,54,INK,15.,0); p.ring(1484,f-188,54,54,COPPER,10.,0); p.ring(1484,f-188,57,57,COPPER_LIT,2.6,.08,2.4,5.6)
    for t in np.linspace(0,2*np.pi,11)[:-1]: p.poly([(1484+k*np.cos(t+d),f-188+k*np.sin(t+d)) for k,d in ((46,-.07),(62,-.07),(62,.07),(46,.07))],INK)
    p.line([(1484,f-128),(1484,f-168)],LIT,4.,0); p.line([(1476,f-184),(1478,f-170),(1490,f-170),(1492,f-184)],PALE,2.6,0)
    p.line(arc(1484,f-190,74,84,np.pi*1.0,np.pi*2.0),(96,118,142),2.6,.12); p.line([(1410,f-190),(1410,f-130)],(96,118,142),2.4,.12); p.line([(1558,f-190),(1558,f-130)],(96,118,142),2.4,.12); p.oval(1484,f-278,6,6,LIT)
    p.line([(1556,f-116),(1590,f-108),(1614,f-70),(1640,f-60)],INK,4.,0); p.rect(1362,f-140,1394,f-106,MID,LIT); p.line([(1368,f-126),(1388,f-126)],EMBER,3.,0); p.put(wall,1.,1.2,shade=.35)
    # The tube counter it drove. It stopped below zero.
    p = Prop(1660,f-330,1850,f+6,383); p.rect(1680,f-312,1830,f-3,MID,LIT); p.sweep([(1680,f-312),(1830,f-312),(1830,f-3),(1680,f-3)],FACE,12,6.); p.box(1690,f-296,1820,f-240,(12,9,9)); text(p,1696,f-288,"−00:07",30,(236,146,74),.0)
    for r in range(3):
        y = f-226+r*68; p.rect(1692,y,1818,y+54,DARK,FACE)
        for i in range(5): p.oval(1706+i*24,y+16,4.5,4.5,EMBER if (i*3+r)%4 == 0 else LIT); p.line([(1706+i*24,y+30),(1706+i*24,y+46)],INK,3.,0)
    p.line([(1700,f-160),(1724,f-120),(1716,f-88)],COPPER_LIT,2.2,0); p.line([(1790,f-160),(1770,f-130),(1800,f-92)],(140,58,46),2.2,0); p.put(wall,1.,1.2,shade=.4)
    glow(wall,1755,f-268,90,50,(70,36,16),.7,.1)

def canteen(wall, s):
    """Here a second got stuck. Nobody has moved these things since, and nothing holds them up."""
    f = wall.floor; c = (2020,f-190); glow(wall,*c,190,190,(44,36,26),.9,.2)
    p = Prop(1840,f-370,2210,f+14,391)
    for k,g in ((1.,.30),(.86,.45),(.70,.55)):
        for a in (.2,1.7,3.3,4.7): p.line(arc(*c,164*k,164*k,a+k,a+k+1.15),(112,92,68),2.2,g)
    def piece(x,y,t,pts,face,edge):
        R = lambda a,b,m=1.: (x+m*(a*np.cos(t)-b*np.sin(t)),y+m*(a*np.sin(t)+b*np.cos(t))); p.poly([R(a,b,1.10) for a,b in pts],INK); q = [R(a,b) for a,b in pts]; p.poly(q,face); p.line(q+[q[0]],edge,2.,.15)
    # A stool, falling.
    for a,b in (((2050,f-116),(2102,f-54)),((2084,f-138),(2142,f-92)),((2062,f-126),(2124,f-60))): p.beam(a,b,6,MID)
    piece(2058,f-136,.72,[(-42,-7),(42,-7),(42,7),(-42,7)],FACE,PALE)
    # The cup, and the tea that never landed.
    piece(1960,f-262,-1.0,[(-14,-17),(14,-17),(12,17),(-12,17)],(140,136,124),PALE); p.ring(1946,f-250,8,8,(140,136,124),3.4,0)
    p.poly([(1976,f-254),(1998,f-250),(2016,f-232),(2022,f-206),(2012,f-190),(2006,f-212),(1994,f-230),(1974,f-238)],(118,74,44)); p.line([(1978,f-252),(1998,f-247),(2014,f-230),(2019,f-206)],WARM,2.4,.08)
    for x,y,r in ((2016,176,5),(2002,166,4),(2028,160,3.4),(2010,146,3),(2036,192,3)): p.oval(x,f-y,r,r*1.2,(130,84,50)); p.oval(x-1,f-y-1,1.4,1.4,WARM)
    # A plate in the middle of breaking.
    for x,y,t in ((1912,176,.3),(1940,158,1.5),(1920,132,2.6),(1952,124,3.9),(1900,146,5.)): piece(x,f-y,t,[(-13,-9),(12,-4),(4,13)],(96,110,132),PALE)
    piece(2086,f-262,.4,[(-24,-15),(22,-17),(25,14),(-22,16)],PAPER,PALE); piece(2126,f-222,-.5,[(-18,-12),(18,-12),(18,12),(-18,12)],PAPER,PALE); p.put(wall,1.,1.1,shade=.22)
    # Stakes around it, still blinking.
    p = Prop(1826,f-150,2216,f+26,392)
    for x in (1850,2190): p.beam((x,f-104),(x,f-4),7,DARK); p.beam((x-16,f-3),(x+16,f-3),6,DARK); p.oval(x,f-114,9,9,INK); p.oval(x,f-114,6,6,WARM)
    p.line([(1850,f-84),(1930,f-66),(2020,f-60),(2110,f-66),(2190,f-84)],(142,112,62),3.4,.25); p.put(wall,1.,1.1,shade=.2)
    for x in (1850,2190): glow(wall,x,f-114,34,34,(86,58,28),.8,.1)
    # A pendulum that leans, and stays.
    p = Prop(2260,f-370,2420,f+6,393); p.rect(2276,f-352,2404,f-3,(46,38,38),(118,92,74)); p.box(2288,f-338,2392,f-60,(10,14,20)); p.line([(2300,f-330),(2300,f-90)],(70,88,104),3.,.2)
    p.oval(2340,f-326,6,6,LIT); p.line([(2340,f-326),(2374,f-134)],COPPER_LIT,3.6,0); p.oval(2376,f-122,16,16,INK); p.oval(2375,f-122,13,13,(164,116,72)); p.oval(2370,f-127,5,5,(222,178,122)); p.line([(2340,f-314),(2340,f-84)],LIT,1.4,.45)
    p.line(arc(2340,f-326,232,232,np.pi*.42,np.pi*.58,14),LIT,2.,.1); p.rect(2292,f-50,2388,f-16,(36,30,32),(96,76,64)); p.put(wall,1.,1.2,shade=.35)

def office(wall, s):
    """The plan of it all: the days tied with thread, the model, and the case the stone was kept in."""
    f = wall.floor; glow(wall,700,480,420,190,(17,22,36),.95); red = (176,62,50)
    p = Prop(290,320,560,f+6,401); p.rect(306,340,546,540,(64,52,46),(122,96,76),4.); pts = [(338,372),(404,398),(468,368),(516,420),(478,482),(410,466),(346,502)]
    for i,(x,y) in enumerate(pts): k = 17 if i%2 else 21; p.poly([(x-k-1,y-13),(x+k,y-15),(x+k+1,y+14),(x-k,y+15)],INK); p.poly([(x-k+1,y-11),(x+k-2,y-13),(x+k-1,y+12),(x-k+2,y+13)],PAPER if i%3 else (70,84,104)); p.line([(x-k+6,y),(x+k-6,y-1)],INK,1.6,.1); p.line([(x-k+6,y+6),(x+k-12,y+5)],INK,1.6,.1)
    p.line([(x,y-10) for x,y in pts]+[(pts[0][0],pts[0][1]-10)],red,2.4,0)
    for x,y in pts: p.oval(x,y-10,3.4,3.4,red)
    p.rect(320,f-128,532,f-3,MID,LIT)
    for i in range(4): y = f-122+i*30; p.box(326,y,526,y+26,DARK); p.line([(328,y),(524,y)],FACE,2.,.1); p.line([(410,y+13),(442,y+13)],PALE,3.,0)
    p.poly([(350,f-130),(450,f-134),(462,f-130)],PAPER); p.put(wall,1.,1.2,shade=.35)
    # Model of the chamber.
    p = Prop(590,f-340,1010,f+6,402); p.rect(610,f-96,990,f-82,FACE,PALE); p.beam((634,f-80),(626,f-3),9,DARK); p.beam((966,f-80),(974,f-3),9,DARK); p.beam((632,f-34),(968,f-34),6,DARK,FACE); x = 800
    p.rect(670,f-108,930,f-98,(66,50,42),(130,98,74))
    for q in (-1,1):
        for k,(w,h) in enumerate(((32,46),(26,54),(20,34))): b = f-110-sum((46,54,34)[:k]); p.rect(min(x+q*82,x+q*(82+w)),b-h+3,max(x+q*82,x+q*(82+w)),b,MID,LIT)
    p.box(x-78,f-250,x+78,f-108,INK); p.box(x-74,f-246,x+74,f-110,DARK)
    dome = arc(x,f-242,104,62,np.pi,2*np.pi,24); p.poly([(a+(a-x)*.04,b-4) for a,b in dome]+[(x+108,f-234),(x-108,f-234)],INK); p.poly(dome,(48,66,100)); p.sweep(dome,(70,90,128),14,7.)
    for t in (-.62,-.3,.0,.3,.62): p.line([(x+t*20,f-303),(x+t*90,f-280),(x+t*150 if abs(t)<.6 else x+t*160,f-243)],INK,2.4,.05)
    p.line(dome[4:20],PALE,2.4,.2); p.rect(x-13,f-322,x+13,f-304,MID,LIT)
    p.rect(x-50,f-228,x+50,f-112,(52,48,46),WARM,3.); p.ring(x,f-172,37,37,WARM,4.,.04); p.ring(x,f-172,30,30,EMBER,2.,.2); p.oval(x+20,f-146,5,5,(250,226,180))
    p.line([(x+130,f-200),(x+170,f-226)],PALE,1.6,0); p.line([(x-126,f-176),(x-166,f-196)],PALE,1.6,0); p.box(x+168,f-238,x+196,f-222,PAPER); p.box(x-194,f-208,x-166,f-192,PAPER); p.put(wall,1.,1.2,shade=.35)
    glow(wall,x,f-172,110,90,(66,46,24),.7,.15)
    # A case with a clamp in it. Nothing in the clamp.
    p = Prop(2130,f-320,2310,f+6,403); p.rect(2164,f-126,2276,f-3,MID,LIT); p.sweep([(2164,f-126),(2276,f-126),(2276,f-3),(2164,f-3)],FACE,7); p.box(2180,f-94,2260,f-70,INK); text(p,2185,f-93,"ДЭЭЖ 1",17,WARM,.02); p.rect(2150,f-140,2290,f-128,FACE,PALE)
    p.box(2174,f-262,2266,f-142,(18,26,38)); p.poly(arc(2220,f-262,46,40,np.pi,2*np.pi,16),(18,26,38)); p.line([(2174,f-142),(2174,f-262)]+arc(2220,f-262,46,40,np.pi,2*np.pi,16)+[(2266,f-142)],(124,146,170),3.,.06); p.line([(2188,f-250),(2188,f-164)],(124,146,170),3.4,.25)
    p.line([(2220,f-142),(2220,f-176)],LIT,5.,0)
    for q in (-1,1): p.line([(2220,f-176),(2220+q*20,f-190),(2220+q*17,f-216)],COPPER_LIT,4.,0)
    p.put(wall,1.,1.2,shade=.35); glow(wall,2220,f-200,60,50,(40,30,18),.6,.1)

def escape(wall, s):
    """A second core, strapped down for the road."""
    f = wall.floor; glow(wall,330,430,420,260,(16,20,34),1.); y = f-206
    p = Prop(40,f-370,640,f+16,411); p.rect(66,f-64,600,f-40,DARK,LIT)
    for x in (120,210,460,550): p.oval(x,f-24,25,25,INK); p.oval(x,f-24,20,20,(24,28,38)); p.ring(x,f-24,20,20,LIT,2.2,.2,3.,5.9); p.oval(x,f-24,7,7,FACE)
    for x in (150,330,510): p.poly([(x-40,f-66),(x-30,f-112),(x+30,f-112),(x+40,f-66)],INK); p.poly([(x-34,f-68),(x-26,f-108),(x+26,f-108),(x+34,f-68)],(56,45,40))
    p.oval(110,y,46,112,INK); p.box(110,y-112,540,y+112,INK); p.oval(540,y,46,112,INK); p.oval(110,y,41,107,MID); p.box(110,y-107,540,y+107,(36,46,68)); p.sweep([(110,y-107),(540,y-107),(540,y+107),(110,y+107)],(52,66,94),24,9.)
    p.oval(540,y,41,107,(48,60,86)); p.ring(540,y,30,84,INK,3.,.03); p.oval(540,y,13,32,INK); p.oval(540,y,9,26,(60,46,36)); p.line(arc(540,y,8,24,2.4,5.2,10),WARM,2.6,.05)
    for t in np.linspace(0,2*np.pi,11)[:-1]: p.oval(540+36*np.cos(t),y+96*np.sin(t),3.4,5,PALE)
    p.line([(110,y-106),(540,y-106)],PALE,3.4,.12)
    for x in (176,300,424): p.poly([(x-9,y-114),(x+9,y-114),(x+9,y+112),(x-9,y+112)],INK); p.box(x-6,y-111,x+6,y+109,(112,88,58)); p.rect(x-11,y+34,x+11,y+58,MID,PALE)
    text(p,190,y-44,"ЦӨМ",40,(120,130,146),.02); text(p,318,y-62,"02",66,(120,130,146),.02)
    for i in range(9): p.poly([(120+i*46,y+86),(142+i*46,y+86),(130+i*46,y+104),(108+i*46,y+104)],(132,104,58) if i not in (1,4,6) else INK)
    p.line([(600,f-52),(622,f-52)],LIT,7.,0); p.put(wall,1.,1.5,shade=.45); glow(wall,540,y,50,70,(48,32,16),.6,.1)
