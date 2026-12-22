# Claude, 2026-12-23. The workshop after №2 took the bar off its right door: the approved
# painting with the bar painted out and the doorway standing open. Run from the repo root.
import random
from PIL import Image, ImageDraw
random.seed(5)
room = Image.open("prototype/workshop/room.png").convert("RGB")
out = room.copy()
# Wall and frame either side of the bar, copied from just above it.
for x0, x1, y0, y1, up in [(1566,1608,535,590,75),(1784,1822,455,520,80)]:
    out.paste(room.crop((x0,y0-up,x1,y1-up)), (x0,y0))
S = 3
big = out.resize((out.width*S, out.height*S), Image.LANCZOS); d = ImageDraw.Draw(big)
def poly(pts, col, wob=2.):
    p = []
    for (ax,ay),(bx,by) in zip(pts, pts[1:]+pts[:1]):
        n = max(1,int(max(abs(bx-ax),abs(by-ay))/12))
        p += [((ax+(bx-ax)*k/n+random.gauss(0,wob))*S,(ay+(by-ay)*k/n+random.gauss(0,wob))*S) for k in range(n)]
    d.polygon(p, fill=col)
poly([(1610,342),(1780,342),(1780,706),(1610,706)], (6,6,9))
poly([(1742,350),(1782,338),(1782,712),(1742,690)], (31,36,54))        # the leaf, swung away
poly([(1748,356),(1757,353),(1757,694),(1748,690)], (52,61,86), 1.)
for i in range(9):  # a warm breath of light from the switch room beyond
    y = 700-random.uniform(0,10); x = random.uniform(1618,1700)
    d.line([(x*S,y*S),((x+random.uniform(14,50))*S,(y-1)*S)], fill=(104,76,48), width=5)
out = big.resize(out.size, Image.LANCZOS)
out.crop((1540,300,1877,740)).save("prototype/workshop/open_door.png")
