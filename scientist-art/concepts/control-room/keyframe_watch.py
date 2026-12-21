# Claude, 2026-12-22: key frame "№1 watches Camera 03 in the control room".
# Composite of Claude's coded room draft (claude-paint-v3), the existing Camera 03
# still and №1's approved walk sprite. Not final art.
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = sys.argv[1]; OUT = sys.argv[2]
room = Image.open(f"{ROOT}/scientist-art/concepts/control-room/claude-paint-v3.png").convert("RGBA")
W, H = room.size; FLOOR = 712
# 1. Camera 03 picture inside the CRT: cold monochrome, scan lines, dark rounded edges
sx0, sy0, sx1, sy1 = 842, 415, 1088, 563
sw, sh = sx1-sx0, sy1-sy0
feed = Image.open(f"{ROOT}/scientist-art/concepts/camera-03/push.png").convert("L")
feed = feed.crop((60, 0, 1318, 600)).resize((sw, sh), Image.LANCZOS)
f = np.asarray(feed).astype(float)/255
f = np.clip(f*1.25+0.06, 0, 1)
rgb = np.stack([f*150+18, f*205+30, f*215+38], -1)
rgb[::3] *= 0.72                                  # scan lines
yy, xx = np.mgrid[0:sh, 0:sw]
edge = np.clip(1 - (((xx-sw/2)/(sw/2))**4 + ((yy-sh/2)/(sh/2))**4)*0.6, 0.25, 1)
rgb *= edge[..., None]
screen = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).convert("RGBA")
mask = Image.new("L", (sw, sh), 0); ImageDraw.Draw(mask).rounded_rectangle([0,0,sw-1,sh-1], radius=24, fill=255)
room.paste(screen, (sx0, sy0), mask)
# 2. the picture's light: a soft cyan spill on the desk, the floor and №1's front
spill = Image.new("RGBA", (W, H), (0,0,0,0))
d = ImageDraw.Draw(spill)
d.ellipse([700, 520, 1250, 760], fill=(110,170,190,46))
spill = spill.filter(ImageFilter.GaussianBlur(40))
room = Image.alpha_composite(room, spill)
# 3. №1 standing, facing the screen, at game scale (312 px), cool-tinted, floor shadow
walk = Image.open(f"{ROOT}/prototype/walk.png").convert("RGBA").crop((0,17,543,704))
s = 312/687; walk = walk.resize((int(543*s), 312), Image.LANCZOS)
a = np.asarray(walk).astype(float)
a[..., :3] *= np.array([0.72, 0.80, 0.94])
# rim light on the side that faces the screen (right half of the silhouette)
alpha = a[..., 3] > 10
for y in range(alpha.shape[0]):
    xs = np.where(alpha[y])[0]
    if xs.size: k = 0.32 * (1 - y/alpha.shape[0]*0.7); seg = slice(max(xs.max()-2,0), xs.max()+1); a[y, seg, :3] = a[y, seg, :3]*(1-k) + np.array([110,160,175])*k
walk = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
fx = 735
sh_ = Image.new("RGBA", (W, H), (0,0,0,0))
ImageDraw.Draw(sh_).ellipse([fx-70, FLOOR-8, fx+90, FLOOR+8], fill=(3,4,8,200))
room = Image.alpha_composite(room, sh_.filter(ImageFilter.GaussianBlur(3)))
room.alpha_composite(walk, (fx - walk.width//2, FLOOR - 312))
room.convert("RGB").save(OUT)
