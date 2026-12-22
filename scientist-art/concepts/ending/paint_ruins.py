# Claude, 2026-12-23. Coded draft of the ruined world for the last scene. Not final art:
# it fixes composition, light and parallax until a painted version replaces the layers.
# Run from the repo root: python3 -I scientist-art/concepts/ending/paint_ruins.py
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
random.seed(20); np.random.seed(20)
H, FLOOR, S = 846, 742, 2
TRAVEL = 1700  # how far the camera drifts before it finds him
INK, NIGHT, SKY, SLATE, PALE = (7,7,10), (16,19,33), (27,33,54), (47,58,84), (92,108,138)
EMBER, FIRE = (120,66,36), (226,150,78)

class Layer:
    def __init__(self, width, fill=(0,0,0,0)):
        self.w = width; self.im = Image.new("RGBA", (width*S, H*S), fill); self.d = ImageDraw.Draw(self.im)
    def poly(self, pts, col, wob=2., step=11):
        out = []
        for (x0,y0),(x1,y1) in zip(pts, pts[1:]+pts[:1]):
            n = max(1, int(math.hypot(x1-x0,y1-y0)/step))
            for k in range(n):
                out.append(((x0+(x1-x0)*k/n+random.gauss(0,wob))*S, (y0+(y1-y0)*k/n+random.gauss(0,wob))*S))
        self.d.polygon(out, fill=col if len(col)==4 else col+(255,))
    def dry(self, x, y, length, width, angle, col, hair=2.2, miss=.2):
        """A nearly dry flat brush: parallel hairs that start, stop and skip."""
        c, s = math.cos(angle), math.sin(angle)
        for b in range(int(width/hair)+1):
            off = b*hair-width/2; a = random.uniform(0,.22)*length; e = length*(1-random.uniform(0,.3))
            while a < e:
                run = random.uniform(14,60)
                if random.random() > miss:
                    z = min(e,a+run)
                    self.d.line([((x+a*c-off*s)*S,(y+a*s+off*c)*S),((x+z*c-off*s)*S,(y+z*s+off*c)*S)],
                                fill=col+(255,), width=int(hair*S*random.uniform(.7,1.35)))
                a += run
    def line(self, a, b, w, col=INK):
        n = max(2,int(math.hypot(b[0]-a[0],b[1]-a[1])/max(.6,w*.22))); k = random.uniform(0,6)
        for i in range(n+1):
            t = i/n; r = w/2*(.8+.25*math.sin(k+t*8)); x = a[0]+(b[0]-a[0])*t; y = a[1]+(b[1]-a[1])*t
            self.d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S], fill=col+(255,))
    def save(self, name):
        im = self.im.resize((self.w,H), Image.LANCZOS); a = np.asarray(im).astype(np.int16).copy()
        a[...,:3] += np.random.normal(0,2.4,a.shape[:2]+(1,)).astype(np.int16)
        Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save("prototype/ending/"+name)

def ruin(l, x, base, w, h, face, side, sky=None, lean=0):
    """A gutted block: torn crown, see-through windows, one face in ink, bent rebar."""
    # Whole bays are missing: the skyline breaks in steps, with a few slanting tears.
    bays = max(3, int(w/31)); cut = random.uniform(.15,.85); crown = []
    for i in range(bays):
        t = (i+.5)/bays; gone = min(.72, .75*abs(t-cut)+random.choice([0,0,.06,.14,.22]))
        y0 = base-h*(1-gone); y1 = y0+random.choice([0,0,0,random.uniform(-30,30)])
        crown += [(x+w*i/bays+lean, y0), (x+w*(i+1)/bays+lean-3, y1)]
    l.poly([(x,base)]+crown+[(x+w,base)], face, 2.4)
    dark = x+w*random.uniform(.58,.74)
    l.poly([(dark,base)]+[(max(px,dark+random.uniform(-6,6)),py+6) for px,py in crown if px>dark-30]+[(x+w,base)], side, 2)
    fw, fh = 31, 47
    for r in range(int(h/fh)):
        for c in range(int((w-22)/fw)):
            wx, wy = x+15+c*fw, base-34-r*fh
            top = np.interp(wx, [p[0]-lean for p in crown], [p[1] for p in crown])
            if wy-26 < top+14 or random.random() < .34: continue
            hole = (0,0,0,0) if random.random() < .42 and wy-60 < top+h*.35 else INK
            l.poly([(wx,wy),(wx+1,wy-25),(wx+17,wy-24),(wx+16,wy)], hole, 1.1, 8)
    for i in range(int(w/42)):
        px, py = random.choice(crown); a = -1.5+random.gauss(0,.5); q = random.uniform(18,50)
        l.line((px,py+6),(px+math.cos(a)*q,py+math.sin(a)*q),2.4,side)
    for i in range(int(w/7)):  # soot climbs from the street and from some windows
        l.dry(x+random.uniform(6,w-6), base-random.uniform(0,h*.3), random.uniform(50,150), random.uniform(10,24), -1.45+random.gauss(0,.12), side, 3, .45) if random.random() < .5 else None
    for i in range(int(w*h/9000)):
        l.dry(x+random.uniform(0,w*.5), base-random.uniform(10,h*.55), random.uniform(20,70), random.uniform(6,18), -.7, tuple(min(255,int(v*1.22)) for v in face), 2, .4)

def rubble(l, x0, x1, base, tall, face, light):
    x = x0
    while x < x1:
        w = random.uniform(26,110); h = random.uniform(.25,1)*tall
        l.poly([(x,base+8),(x+w*random.uniform(.1,.4),base-h),(x+w*random.uniform(.55,.9),base-h*random.uniform(.5,.95)),(x+w,base+8)], face, 2.4, 9)
        if random.random() < .45: l.dry(x+w*.2, base-h*.55, w*.5, h*.2, -.35, light, 2, .35)
        x += w*random.uniform(.35,.8)

# 1 sky -------------------------------------------------------------------------------
sky = Layer(1860+int(TRAVEL*.12)+4, NIGHT+(255,))
for i in range(520):
    y = random.uniform(60,700); warm = max(0,(y-420)/300)*random.uniform(.2,1)
    c = tuple(int(a+(b-a)*warm*.75) for a,b in zip(random.choice([SKY,NIGHT,(22,27,45),(35,43,66)]), (92,58,46)))
    sky.dry(random.uniform(-200,sky.w), y, random.uniform(120,430), random.uniform(14,50), -.34+random.gauss(0,.05), c, 3.4, .3)
for i in range(26): sky.dry(random.uniform(700,1500), random.uniform(170,330), random.uniform(130,330), random.uniform(12,34), -.42, random.choice([SLATE,(60,72,100),(40,50,75)]), 3.2, .32)
for cx, tilt in [(330,.30),(1130,.22),(1690,.33)]:   # smoke columns lean with the wind
    for k in range(70):
        t = random.random()**.8; y = 640-t*560
        sky.dry(cx+t*560*tilt+random.gauss(0,16+70*t), y, random.uniform(50,150)*(1+t), 14+40*t, -1.0+random.gauss(0,.1), random.choice([INK,(11,12,18),(15,16,24)]), 3.2, .24)
for i in range(70): sky.dry(random.uniform(-200,sky.w), random.uniform(-20,78), random.uniform(240,520), random.uniform(34,74), random.gauss(-.12,.08), INK, 3.6, .1)
for i in range(16):
    x = random.uniform(0,sky.w); y = random.uniform(80,140); sky.poly([(x,y-60),(x+random.uniform(160,380),y-50),(x-random.uniform(40,150),y+random.uniform(20,90))], INK, 5)
sky.save("ruins_sky.png")

# 2 far city --------------------------------------------------------------------------
far = Layer(1860+int(TRAVEL*.42)+4)
x = -40
while x < far.w:
    w = random.uniform(90,220); ruin(far, x, 700, w, random.uniform(130,370), (24,28,45), (15,17,28)); x += w*random.uniform(.8,1.25)
rubble(far, -40, far.w+40, 700, 46, (18,20,32), (34,41,62))
far.poly([(-20,694),(far.w+20,694),(far.w+20,H+20),(-20,H+20)], (15,17,27), 3)
far.save("ruins_far.png")

# 3 street he walks on ------------------------------------------------------------------
mid = Layer(1860+TRAVEL+4)
for x, w, h in [(-60,330,520),(560,250,330),(1060,420,585),(1660,240,390),(2290,300,470),(2790,260,560),(3090,250,330),(3370,260,500)]:
    ruin(mid, x, FLOOR-6, w, h, (36,43,64), (10,11,17))
def pylon(x, lean, h):
    top = (x+lean, FLOOR-h)
    for s in (-34,34): mid.line((x+s,FLOOR), top, 6)
    for i in range(1,6):
        t = i/6; w = 34*(1-t); y = FLOOR-h*t; cx = x+lean*t; mid.line((cx-w,y),(cx+w*.7,y-h*.11),3)
    for t in (.8,.93): mid.line((x+lean*t-66,FLOOR-h*t+14),(x+lean*t+66,FLOOR-h*t-10),5)
    return top
a, b = pylon(930,-46,410), pylon(1735,120,340)
for sx, sy, ex, ey in [(a[0]-50,a[1]+60,430,FLOOR-20),(a[0]+60,a[1]+40,1180,FLOOR-300),(b[0]-40,b[1]+40,1420,FLOOR-260),(b[0]+60,b[1]+40,2060,FLOOR-8)]:
    prev = (sx,sy)
    for k in range(1,15):
        t = k/14; p = (sx+(ex-sx)*t, sy+(ey-sy)*t+math.sin(t*math.pi)*70); mid.line(prev,p,2.6); prev = p
rubble(mid, -40, mid.w+40, FLOOR-4, 62, (20,22,33), (52,62,88))
# a burnt-out bus and a dead tank: the war, told with two shapes
B = (22,25,37)
mid.poly([(330,FLOOR-2),(322,FLOOR-104),(346,FLOOR-140),(600,FLOOR-126),(640,FLOOR-92),(644,FLOOR+4)], B, 2)
for k in range(6): mid.poly([(352+k*44,FLOOR-74),(354+k*44,FLOOR-118),(388+k*44,FLOOR-115),(386+k*44,FLOOR-72)], INK, 2)
mid.dry(340,FLOOR-134,250,9,.05,(66,77,104),2,.3)
for cx in (395,570): mid.d.ellipse([(cx-27)*S,(FLOOR-34)*S,(cx+27)*S,(FLOOR+14)*S], fill=INK+(255,))
T = 2250
mid.poly([(T-150,FLOOR+4),(T-176,FLOOR-34),(T-138,FLOOR-66),(T+150,FLOOR-72),(T+186,FLOOR-40),(T+160,FLOOR+6)], INK, 2.5)
mid.poly([(T-120,FLOOR-62),(T-96,FLOOR-88),(T+128,FLOOR-94),(T+158,FLOOR-66)], B, 2)
mid.poly([(T-62,FLOOR-86),(T-42,FLOOR-126),(T+56,FLOOR-132),(T+84,FLOOR-90)], (28,32,47), 2)
mid.line((T-50,FLOOR-108),(T-238,FLOOR-64),12); mid.line((T-226,FLOOR-67),(T-248,FLOOR-61),17)
mid.dry(T-88,FLOOR-90,210,8,-.03,(70,82,110),2,.3); mid.dry(T-34,FLOOR-126,82,7,-.05,(78,90,118),2,.3)
for k in range(6):
    cx = T-122+k*51; mid.d.ellipse([(cx-19)*S,(FLOOR-34)*S,(cx+19)*S,(FLOOR+3)*S], fill=(24,27,38,255)); mid.d.ellipse([(cx-7)*S,(FLOOR-22)*S,(cx+7)*S,(FLOOR-8)*S], fill=INK+(255,))
# ground
mid.poly([(-20,FLOOR-6),(mid.w+20,FLOOR-6),(mid.w+20,H+20),(-20,H+20)], (17,19,29), 3)
for i in range(330): mid.dry(random.uniform(-60,mid.w), FLOOR+random.uniform(0,34), random.uniform(50,220), random.uniform(3,10), random.gauss(0,.03), random.choice([(38,46,67),(30,36,54),(24,28,43),SLATE]), 2, .35)
for fx in (742,1500,2580):  # low fires: their light lies on the street
    for i in range(26): mid.dry(fx+random.gauss(0,95)-40, FLOOR+random.uniform(0,30), random.uniform(40,130), random.uniform(3,8), 0., random.choice([EMBER,(82,49,33),(160,96,52)]), 2, .4)
    rubble(mid, fx-46, fx+46, FLOOR+2, 34, INK, EMBER)
for i in range(110): mid.dry(random.uniform(-100,mid.w), random.uniform(FLOOR+48,H+20), random.uniform(200,460), random.uniform(20,52), random.gauss(0,.04), INK, 3, .1)
# Still, painted fires: the same torn strokes as the city, dark red outside, pale at the heart.
keep = random.getstate()
def lick(x, y, tall, wide, lean, col):
    left, right = [], []
    for k in range(9):
        t = k/8; w = wide*math.sin(math.pi*(.34+.66*t))*(1-.25*t); cx = x+lean*t*t
        left.append((cx-w,y-tall*t)); right.append((cx+w*.8,y-tall*t))
    mid.poly(left+right[::-1], col, 1.3, 6)
for n, fx in enumerate((742,1500,2580)):
    random.seed(70+n)
    for i in range(30):  # broken warm strokes on the air and wreckage around it
        mid.dry(fx+random.gauss(0,42), FLOOR-random.uniform(4,78), random.uniform(16,46), random.uniform(3,8), -1.15+random.gauss(0,.25), random.choice([(58,34,32),(74,41,33),(92,50,34)]), 2, .45)
    spots = [(-33,.55),(-17,.85),(1,1.15),(17,.8),(32,.5)]
    for dx, k in spots: lick(fx+dx, FLOOR+3, 66*k*random.uniform(.85,1.15), 13, random.uniform(5,15), (134,58,31))
    for dx, k in spots: lick(fx+dx+random.uniform(-3,3), FLOOR+3, 45*k, 9, random.uniform(3,10), (203,108,48))
    for dx, k in spots[1:4]: lick(fx+dx, FLOOR+3, 27*k, 5.5, 4, (246,196,122))
    for i in range(16): mid.dry(fx+random.gauss(2,24), FLOOR-random.uniform(2,48), random.uniform(9,24), 3.5, -1.3+random.gauss(0,.2), random.choice([(134,58,31),(203,108,48),(88,40,28)]), 1.6, .3)
    for i in range(9): mid.poly([(fx+q[0],FLOOR+q[1]) for q in [(-52+i*12,8),(-46+i*12,-random.uniform(2,11)),(-36+i*12,8)]], INK, 1.4, 5)
    for i in range(12): mid.dry(fx+random.gauss(16,30), FLOOR-random.uniform(60,140), 7, 1.6, -1.1, (190,98,46), 1.6, 0)
random.setstate(keep)
mid.save("ruins_street.png")

# 4 foreground, out of focus black ---------------------------------------------------------
near = Layer(1860+int(TRAVEL*1.35)+4)
for x0, x1, tall in [(-60,330,120),(1010,1330,70),(1900,2240,110),(2420,2900,130),(3900,4230,150)]:
    rubble(near, x0, x1, H+8, tall, INK, (18,20,30))
for x, lean, h in [(120,40,330),(2060,-90,260),(2560,50,380),(4040,-40,430)]:
    near.line((x,H),(x+lean,H-h),13); near.line((x+lean*.6,H-h*.6),(x+lean*.6+70,H-h*.72),8)
near.im = near.im.filter(ImageFilter.GaussianBlur(3))
near.d = ImageDraw.Draw(near.im); near.save("ruins_near.png")
