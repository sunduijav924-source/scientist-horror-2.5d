# Claude, 2026-12-23. Derives the confrontation and ending cels from approved art only.
# Run from the repo root: python3 -I scientist-art/concepts/ending/build_art.py
#   aim.png         №1 raising, aiming and recoiling: pose 5 of inventory/hold.png with the
#                   forearm and hand turned at the elbow and wrist (temporary, not new art)
#   stone_gone.png  feathered patch of the machine's own glass, laid over the painted stone
#   stone_hand.png  the hand from energy-stone-v1.png
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
P = "prototype/"
CELL = (368, 460)
S = 4  # cut and turn at 4x, then reduce

def poly(points):
    m = Image.new("L", (CELL[0]*S, CELL[1]*S), 0)
    ImageDraw.Draw(m).polygon([(x+360, y+240) for x, y in points], fill=255)
    return m

hold = Image.open(P+"inventory/hold.png").convert("RGBA")
base = hold.crop((736, 460, 1104, 920)).resize((CELL[0]*S, CELL[1]*S), Image.LANCZOS)
# Coordinates are in the 4x close-up whose origin is (90,60) in the cell.
FOREARM = poly([(318,400),(440,398),(610,528),(604,560),(570,600),(545,652),(515,636),(400,520),(300,446)])
HAND = poly([(600,548),(700,556),(830,690),(785,735),(690,695),(585,690),(560,640),(574,598)])
COAT = poly([(150,0),(486,300),(494,440),(534,655),(534,900),(150,900)])
ELBOW, WRIST = (360+345, 240+448), (360+588, 240+590)

def cut(mask):
    part = base.copy(); part.putalpha(ImageChops.multiply(base.getchannel("A"), mask)); return part

arm, hand = cut(FOREARM), cut(HAND)
both = ImageChops.lighter(FOREARM, HAND).filter(ImageFilter.MaxFilter(9))
body = base.copy()
# Outside the coat the old arm disappears. Inside it becomes one more flat ink shadow.
ink = Image.new("RGBA", body.size, (13,13,16,255))
body.paste(ink, (0,0), ImageChops.multiply(both, COAT))
body.putalpha(ImageChops.multiply(body.getchannel("A"), ImageChops.invert(ImageChops.multiply(both, ImageChops.invert(COAT)))))

def pose(elbow, wrist):
    turned = hand.rotate(wrist, Image.BICUBIC, center=WRIST)
    limb = Image.new("RGBA", base.size); limb.alpha_composite(turned); limb.alpha_composite(arm)
    out = body.copy(); out.alpha_composite(limb.rotate(elbow, Image.BICUBIC, center=ELBOW))
    return out.resize(CELL, Image.LANCZOS)

sheet = Image.new("RGBA", (CELL[0]*3, CELL[1]))
for i, turn in enumerate([(20,10),(40,11),(53,22)]):
    sheet.paste(pose(*turn), (i*CELL[0], 0))
sheet.save(P+"ending/aim.png")

room = Image.open(P+"hall.png").convert("RGB")
# Two overlapping dabs of plain glass, up and down the same diagonal streak.
R = 76
near = np.asarray(room.crop((1278-R, 555-R, 1278+R, 555+R))).astype(float)
y, x = np.mgrid[-R:R, -R:R]
src = np.asarray(room.crop((1126-46, 640-46, 1126+46, 640+46))).astype(float)
dab = np.asarray(Image.fromarray(src.astype(np.uint8)).resize((2*R,2*R), Image.LANCZOS)).astype(float)
patch = Image.fromarray(np.clip(dab*.93,0,255).astype(np.uint8)).convert("RGBA")
fade = np.clip((62-np.hypot(x,y))/26,0,1)
fade[:, R+50:] = 0  # the lit window frame on the right stays
patch.putalpha(Image.fromarray((255*fade).astype(np.uint8)))
patch.save(P+"ending/stone_gone.png")

# Hand and sleeve keep the painting's right edge, so the arm enters from the side of the
# screen. Feather the other sides into the flat backdrop used by ending.gd (BACKDROP).
hand = Image.open("scientist-art/concepts/energy-stone-v1.png").convert("RGB").crop((1262,150,1881,836)).convert("RGBA")
w, h = hand.size
y, x = np.mgrid[0:h, 0:w]
alpha = np.clip(np.minimum(np.minimum(x, y), h-1-y)/55., 0, 1)
alpha[(x < 135) & (y > 440)] = 0  # the cable of the neighbouring drawing
hand.putalpha(Image.fromarray((255*alpha).astype(np.uint8)))
hand.save(P+"ending/stone_hand.png")
