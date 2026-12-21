# Claude's coded painting of the control room (2026-12-22). Not approved art: a test of how
# close procedural dry-brush gets to the V3 / workshop room-v1 look. Layout follows
# layout-guide.png. Run: python3 -I paint_control_room.py out.png
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

random.seed(3); np.random.seed(3)
S = 2                                   # paint at 2x, downsample at the end
W, H, FLOOR = 1877, 838, 712
CW, CH = W*S, H*S
INK = (6,6,9); DEEP = (12,14,24); WALL = (24,28,46); WALL2 = (28,36,56)
SLATE = (46,58,84); LIT = (70,88,118); CHALK = (150,168,190); CYAN = (120,170,185)
AMBER = (225,160,80)

canvas = Image.new("RGBA", (CW, CH), WALL + (255,))

def P(x, y): return (x*S, y*S)

def layer(): return Image.new("RGBA", (CW, CH), (0,0,0,0))

def put(l, blur=0):
    global canvas
    if blur: l = l.filter(ImageFilter.GaussianBlur(blur*S))
    canvas = Image.alpha_composite(canvas, l)

def ragged(points, jitter=4, step=14):
    """Subdivide a closed polygon and wobble every vertex, for torn hand-cut edges."""
    out = []
    for i in range(len(points)):
        (x0,y0), (x1,y1) = points[i], points[(i+1)%len(points)]
        n = max(1, int(math.hypot(x1-x0, y1-y0)/step))
        for k in range(n):
            t = k/n
            out.append(P(x0+(x1-x0)*t+random.gauss(0,jitter), y0+(y1-y0)*t+random.gauss(0,jitter)))
    return out

def fill(points, col, a=255, jitter=3, blur=0):
    l = layer(); ImageDraw.Draw(l).polygon(ragged(points, jitter), fill=col+(a,)); put(l, blur)

def ink(p0, p1, w=7, col=INK, a=255, gaps=0.06):
    """A loaded round brush dragged along a line: wobbling width, slight drift, dry tail."""
    l = layer(); d = ImageDraw.Draw(l)
    (x0,y0), (x1,y1) = p0, p1
    L = math.hypot(x1-x0, y1-y0); n = max(2, int(L/1.5))
    drift = random.gauss(0, 1.2); wob = random.uniform(0, 6.28)
    nx, ny = -(y1-y0)/max(L,1), (x1-x0)/max(L,1)
    dry_from = 1 - random.uniform(0.0, 0.25) if random.random() < 0.5 else 2
    for k in range(n+1):
        t = k/n
        if t > dry_from and random.random() < (t-dry_from)*4: continue
        r = w/2 * (0.75 + 0.25*math.sin(wob+t*9)) * (0.55 + 0.45*min(1, t*8, (1-t)*8))
        off = drift*math.sin(t*3.1)
        cx, cy = x0+(x1-x0)*t+nx*off, y0+(y1-y0)*t+ny*off
        d.ellipse([P(cx-r,cy-r), P(cx+r,cy+r)], fill=col+(a,))
    put(l)

def ink_box(x0,y0,x1,y1,w=7):
    for a,b in [((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))]:
        ink((a[0]+random.gauss(0,2),a[1]+random.gauss(0,2)),(b[0]+random.gauss(0,2),b[1]+random.gauss(0,2)),w)

def dry(cx, cy, length, width, angle, col, a=200, density=1.0, bristle=1.6):
    """Dry brush drag: many parallel bristles with dropouts, ragged start and end."""
    l = layer(); d = ImageDraw.Draw(l)
    ca, sa = math.cos(angle), math.sin(angle)
    nb = int(width/bristle*density)
    for b in range(nb):
        off = (b/max(nb-1,1)-0.5)*width + random.gauss(0,bristle*0.4)
        start = random.uniform(0,0.25)*length; end = length - random.uniform(0,0.35)*length
        x = cx + (-length/2+start)*ca - off*sa; y = cy + (-length/2+start)*sa + off*ca
        seg = 0; ba = int(a*random.uniform(0.5,1))
        pos = start
        while pos < end:
            step = random.uniform(6,22)
            if random.random() > 0.18:
                d.line([P(x,y), P(x+step*ca, y+step*sa)], fill=col+(ba,), width=max(1,int(S*bristle*random.uniform(0.6,1.3))))
            x += step*ca; y += step*sa; pos += step
    put(l)

# --- wall: diagonal hatching like room-v1 -------------------------------------------
for i in range(2600):
    x, y = random.uniform(-100,W+100), random.uniform(100,FLOOR+10)
    c = random.choice([WALL2, (20,24,40), (30,40,62), DEEP])
    dry(x, y, random.uniform(60,200), random.uniform(4,12), -0.62+random.gauss(0,0.06), c, a=random.randint(60,140), bristle=1.4)
# darker towards the corners
vig = layer(); dv = ImageDraw.Draw(vig)
for k in range(30):
    dv.rectangle([P(-k*30,-k*12)[0], P(0,0)[1], P(W,0)[0], P(0,H)[1]], outline=None)
mask = Image.new("L",(CW,CH),0); dm = ImageDraw.Draw(mask)
dm.ellipse([P(250,120)[0],P(0,120)[1],P(1700,0)[0],P(0,1000)[1]], fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(220))
dark = Image.new("RGBA",(CW,CH),DEEP+(255,)); dark.putalpha(Image.eval(mask, lambda v: int((255-v)*0.75)))
put(dark)

# --- the cold wedge from the Camera 03 screen: torn diagonal slate patches -----------
def torn_patch(cx, cy, length, width, angle, col, a):
    ca, sa = math.cos(angle), math.sin(angle)
    pts = []
    for (u,v) in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]:
        pts.append((cx+u*length*ca-v*width*sa, cy+u*length*sa+v*width*ca))
    l = layer(); ImageDraw.Draw(l).polygon(ragged(pts, jitter=9, step=10), fill=col+(a,)); put(l)
    for e in (-1, 1):  # bristles fraying out of both long edges
        dry(cx - e*width*0.45*sa, cy + e*width*0.45*ca, length*1.1, width*0.35, angle, col, a=a, bristle=3.2, density=0.9)
for i in range(18):
    t = random.random()
    torn_patch(980+random.gauss(0,260), 470+random.gauss(0,90)-t*40, random.uniform(140,300), random.uniform(26,60),
        -0.72+random.gauss(0,0.07), random.choice([SLATE, LIT, SLATE, (40,50,74)]), random.randint(120,200))
for i in range(30):
    t = random.random()
    x = 980 + random.gauss(0,240); y = 470 + random.gauss(0,90)
    dry(x, y, random.uniform(120,320), random.uniform(18,48), -0.72+random.gauss(0,0.08),
        random.choice([SLATE, LIT, SLATE]), a=random.randint(60,140), bristle=3.4)
for i in range(10):
    dry(970+random.gauss(0,140), 440+random.gauss(0,50), random.uniform(160,300), random.uniform(10,26), -0.72, CHALK, a=random.randint(30,70), bristle=2)

# big black cast shadows, the V3 'one large dark shape' per object
fill([(1380,330),(1430,330),(1430,FLOOR),(1330,FLOOR)], INK, a=170, jitter=6)
fill([(560,300),(640,300),(640,560),(520,600)], INK, a=120, jitter=8)
# --- ceiling: ragged black mass with torn tongues ------------------------------------
fill([(-20,-20),(W+20,-20),(W+20,120),(0,150)], INK, jitter=2)
for i in range(46):
    x = random.uniform(-60, W+60); y = random.uniform(110,175)
    dry(x, y, random.uniform(140,360), random.uniform(24,70), random.choice([-0.18,-0.25,0.12,-0.1]), INK, a=255, bristle=2.6, density=1.3)
for i in range(30):
    dry(random.uniform(0,W), random.uniform(60,130), random.uniform(200,420), 60, random.gauss(-0.1,0.1), INK, a=255, bristle=3, density=1.5)

for i in range(22):
    x = random.uniform(-80, W+40); y0 = random.uniform(120,160)
    tip = (x - random.uniform(60,200), y0 + random.uniform(50,130))
    fill([(x,y0-30),(x+random.uniform(120,320),y0-20),tip], INK, jitter=7)
# ceiling tube, mostly dark
fill([(700,192),(1000,192),(995,206),(705,206)], SLATE, jitter=1.5)
ink_box(700,190,1000,207,5)
ink((760,150),(760,190),5); ink((940,150),(940,190),5)

# --- floor ----------------------------------------------------------------------------
fill([(-20,FLOOR),(W+20,FLOOR-3),(W+20,H+20),(-20,H+20)], DEEP, jitter=2)
for i in range(90):
    dry(random.uniform(0,W), FLOOR+random.uniform(4,24), random.uniform(80,260), random.uniform(4,12), random.gauss(0.02,0.02),
        random.choice([SLATE,(36,44,64),WALL2]), a=random.randint(80,170), bristle=1.6)
ink((-10,FLOOR),(W+10,FLOOR-2),6, gaps=0.2)
for i in range(60):
    dry(random.uniform(-50,W+50), random.uniform(FLOOR+60,H+40), random.uniform(200,500), random.uniform(30,80), random.gauss(0,0.05), INK, a=255, bristle=3, density=1.4)
# light spill on the floor below the screen
fill([(640,FLOOR+2),(1300,FLOOR+2),(1360,FLOOR+40),(600,FLOOR+40)], (40,52,76), a=150, jitter=7)
for i in range(26):
    dry(1000+random.gauss(0,160), FLOOR+random.uniform(8,30), random.uniform(80,240), random.uniform(6,14), 0.02, LIT, a=random.randint(60,140), bristle=1.8)

# --- left door ---------------------------------------------------------------------------
fill([(118,318),(284,318),(284,FLOOR),(118,FLOOR)], (22,27,42), jitter=2)
fill([(236,330),(280,330),(280,FLOOR-4),(240,FLOOR-4)], (14,16,26), jitter=2)
fill([(150,360),(205,360),(205,420),(150,420)], (10,12,20), jitter=2)
ink_box(110,310,292,FLOOR,9); ink_box(148,357,208,423,5)
ink((140,520),(176,520),8); ink((150,515),(150,540),6)
for i in range(8): dry(170+random.gauss(0,20), 470+random.gauss(0,90), random.uniform(60,140), 14, -0.7, (36,44,66), a=110, bristle=2.4)

# --- monitor wall --------------------------------------------------------------------------
def crt(x0,y0,x1,y1, lit=False):
    fill([(x0,y0),(x1,y0),(x1,y1),(x0,y1)], (22,26,40), jitter=2)
    fill([(x1-14,y0+6),(x1,y0),(x1,y1),(x1-10,y1-4)], INK, jitter=1.5)
    sx0, sy0, sx1, sy1 = x0+12, y0+10, x1-22, y1-12
    if lit:
        glow = layer(); ImageDraw.Draw(glow).rectangle([P(sx0-70,sy0-60)[0],P(0,sy0-60)[1],P(sx1+70,0)[0],P(0,sy1+90)[1]], fill=CYAN+(45,))
        put(glow, blur=50)
        l = layer(); ImageDraw.Draw(l).rounded_rectangle([P(sx0,sy0),P(sx1,sy1)], radius=26*S, fill=(78,112,126,255)); put(l)
        l = layer(); ImageDraw.Draw(l).rounded_rectangle([P(sx0+10,sy0+10),P(sx1-10,sy1-10)], radius=22*S, fill=(104,142,154,255)); put(l, blur=10)
        l = layer(); d = ImageDraw.Draw(l)
        for yy in range(int(sy0), int(sy1), 5):
            d.line([P(sx0,yy), P(sx1,yy)], fill=(40,70,84,120), width=S*2)
        put(l)
        for i in range(6): dry(sx0+random.uniform(20,sx1-sx0-20), sy0+random.uniform(15,sy1-sy0-15), random.uniform(30,90), 8, -0.6, CHALK, a=110, bristle=1.4)
    else:
        fill([(sx0,sy0),(sx1,sy0),(sx1,sy1),(sx0,sy1)], (10,12,18), jitter=2)
        dry(sx0+18, sy0+14, 40, 5, -0.6, (40,50,70), a=120, bristle=1.2)
    ink_box(x0,y0,x1,y1,7)
    ink_box(sx0,sy0,sx1,sy1,4)

for i in range(4): crt(660+i*160, 300, 800+i*160, 385)
crt(660,405,800,490); crt(1140,405,1280,490)
crt(830,405,1110,575, lit=True)
fill([(944,575),(996,575),(1004,592),(936,592)], INK, jitter=1.5)

# --- desk ------------------------------------------------------------------------------------
fill([(598,588),(1342,588),(1342,612),(598,612)], (40,48,70), jitter=2)
fill([(598,602),(1342,602),(1342,612),(598,612)], (20,24,36), jitter=1)
fill([(616,612),(1324,612),(1324,FLOOR),(616,FLOOR)], (12,14,22), jitter=2)
ink_box(598,586,1342,613,8); ink((620,613),(620,FLOOR),9); ink((1320,613),(1320,FLOOR),9)
for i in range(16): dry(900+random.gauss(0,200), 591, random.uniform(60,200), 6, 0.0, LIT, a=150, bristle=1.5)
# loose tapes and sheets, very few strokes
fill([(700,576),(760,574),(762,588),(702,588)], (26,30,44), jitter=1.5); ink_box(700,574,762,588,4)
fill([(1140,580),(1200,584),(1196,590),(1136,588)], CHALK, a=200, jitter=1.5)
# tiny ochre indicator
l = layer(); ImageDraw.Draw(l).ellipse([P(1262,452)[0],P(0,452)[1],P(1270,0)[0],P(0,460)[1]], fill=AMBER+(255,)); put(l)
l = layer(); ImageDraw.Draw(l).ellipse([P(1252,442)[0],P(0,442)[1],P(1280,0)[0],P(0,470)[1]], fill=AMBER+(60,)); put(l, blur=6)

# --- archive cabinets --------------------------------------------------------------------------
for k in range(3):
    x0 = 1430+k*130; x1 = x0+115
    fill([(x0,330),(x1,330),(x1,FLOOR),(x0,FLOOR)], (24,28,44), jitter=2)
    fill([(x1-26,334),(x1,330),(x1,FLOOR),(x1-20,FLOOR)], INK, jitter=2)
    ink_box(x0,328,x1,FLOOR,8)
    for r in range(4):
        yy = 380+r*85
        ink((x0+6,yy),(x1-6,yy),5)
        ink((x0+40,yy+30),(x0+70,yy+30),5)
    # deeper shadow on the far right cabinets
    fill([(x0,330),(x1,330),(x1,FLOOR),(x0,FLOOR)], INK, a=40+k*55, jitter=1)

# --- big foreground darkness at both edges, like the approved rooms -----------------------------
for i in range(24):
    dry(random.uniform(-40,60), random.uniform(150,FLOOR), random.uniform(200,400), random.uniform(40,90), 1.45+random.gauss(0,0.1), INK, a=255, bristle=3, density=1.4)
    dry(random.uniform(W-60,W+40), random.uniform(150,FLOOR), random.uniform(200,400), random.uniform(40,90), 1.45+random.gauss(0,0.1), INK, a=255, bristle=3, density=1.4)

# --- paper grain ------------------------------------------------------------------------------------
grain = (np.random.normal(0, 7, (CH, CW, 1))).astype(np.int16)
arr = np.asarray(canvas.convert("RGB")).astype(np.int16) + grain
out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).resize((W, H), Image.LANCZOS)
out.save(sys.argv[1])
