# Claude, 2026-12-23. Creature B, cut out of the approved ward-ab-v2.png by comparing it with
# the same ward without anybody in it (prototype/ward/room.png). Head, both arms and body
# are separate pieces turned at their joints: eight crawling cels, facing left as painted.
# Run from the repo root. Writes prototype/ward/b.png, 4 x 2 cells of 560 x 230.
import math
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
BOX, S = (1255,555,1765,725), 3
W, H = 560, 230
OX, OY = 25, 48            # where the crop sits inside a cell
GROUND = 212               # floor line inside a cell
load = lambda p: Image.open(p).convert("RGB").crop(BOX).resize((510*S,170*S), Image.LANCZOS)
full, empty = load("scientist-art/concepts/subjects/ward-ab-v2.png"), load("prototype/ward/room.png")
d = np.abs(np.asarray(full).astype(int)-np.asarray(empty).astype(int)).max(2)
alpha = Image.fromarray((np.clip((d-13)/12.,0,1)*255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MedianFilter(5))
def mask(points):
    m = Image.new("L", full.size, 0); ImageDraw.Draw(m).polygon(points, fill=255); return m
HULL = mask([(38,462),(38,436),(140,396),(228,410),(322,386),(296,372),(228,378),(92,226),(146,84),(262,62),(336,106),(446,46),(574,34),(664,92),(746,180),(938,234),(990,290),(1044,342),(1160,342),(1240,352),(1332,342),(1396,384),(1494,428),(1496,452),(1200,462),(604,462),(578,478),(392,478),(416,436),(222,452),(110,468)])
SOLID = mask([(1140,352),(1262,372),(1262,452),(1140,456)])           # the door frame behind his shin
CORE = mask([(330,130),(560,60),(700,190),(880,300),(1140,370),(1140,452),(610,452),(596,400),(600,330),(420,330),(350,300)])
alpha = ImageChops.multiply(ImageChops.lighter(ImageChops.lighter(alpha,SOLID),CORE), HULL)
art = full.convert("RGBA"); shin = Image.new("RGBA", full.size, (9,10,16,255))
art.paste(shin,(0,0),ImageChops.multiply(SOLID,Image.fromarray((np.asarray(full.convert("L"))>44).astype(np.uint8)*0+0)))
art.putalpha(alpha)
NEAR = mask([(520,160),(600,172),(596,330),(590,480),(385,482),(392,430),(512,402),(532,340),(530,220)])
FAR = mask([(30,470),(30,430),(140,394),(228,408),(330,382),(400,340),(416,400),(400,440),(220,470)])
HEAD = mask([(80,240),(130,70),(270,50),(338,110),(336,250),(306,390),(220,390)])
def piece(m):
    p = art.copy(); p.putalpha(ImageChops.multiply(alpha,m)); return p
near, far, head = piece(NEAR), piece(FAR), piece(HEAD)
# The body keeps ink under the joints, so a turned arm never opens a hole.
body = art.copy()
body.paste(Image.new("RGBA", full.size, (10,11,17,255)), (0,0), ImageChops.multiply(NEAR, CORE))
away = ImageChops.lighter(FAR, ImageChops.subtract(NEAR,CORE)); away = ImageChops.lighter(away, mask([(80,240),(130,70),(270,50),(300,110),(300,250),(290,390),(220,390)]))
body.putalpha(ImageChops.multiply(alpha, ImageChops.invert(away)))
BELLY = Image.new("RGBA", full.size, (0,0,0,0)); ImageDraw.Draw(BELLY).polygon([(470,250),(640,240),(660,452),(606,458),(560,400),(500,352)], fill=(10,11,16,255))
sheet = Image.new("RGBA", (W*4,H*2))
for i in range(8):
    a = i/8*2*math.pi; c = Image.new("RGBA", (W*S,H*S))
    rise = 5*math.cos(2*a)*S*.6
    def put(p, turn=0., pivot=(0,0), dx=0., dy=0.):
        q = Image.new("RGBA", c.size); q.paste(p,(int(OX*S+dx),int(OY*S+dy)))
        if turn: q = q.rotate(turn, Image.BICUBIC, center=(pivot[0]+OX*S+dx,pivot[1]+OY*S+dy))
        c.alpha_composite(q)
    # positive turn swings a hand forward (left); a hand in the air is lifted as it comes forward
    sw = math.sin(a); fwd = max(0.,math.cos(a)); back = max(0.,-math.cos(a))
    turn = -9*sw
    put(far, turn, (392,350), 0, -max(0,320*math.sin(math.radians(turn))))
    put(BELLY, 0, (0,0), 0, rise)
    put(body, 1.3*math.sin(a+.6), (900,440), 0, rise)
    put(head, 3.2*math.sin(a*1.+1.1), (330,210), 0, rise*1.3)
    put(near, 15*sw, (560,180), 0, rise-14*fwd*S*.5)
    c = c.resize((W,H), Image.LANCZOS)
    sheet.paste(c, ((i%4)*W,(i//4)*H))
sheet.save("prototype/ward/b.png")
