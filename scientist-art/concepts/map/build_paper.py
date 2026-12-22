"""The old evacuation plan the map is drawn on: grey paper, folds, damp, a cup ring, the faded name of the project.
Rooms, marks and the arrow are drawn by the game (prototype/map/map_view.gd)."""
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as blur
W,H = 1480,720
OUT = pathlib.Path(__file__).resolve().parents[3]/"prototype/map/paper.webp"
r = np.random.default_rng(7); y,x = np.mgrid[0:H,0:W].astype(float)
n = lambda s: (lambda a: a/a.std())(blur(r.normal(size=(H,W)),s))
p = np.array([104,103,99.])[None,None]*(1+.05*n(90)+.03*n(24)+.035*n(.8))[...,None]
f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",190); ink = Image.new("L",(W,H),0); d = ImageDraw.Draw(ink)
d.text((52,520),"ICARUS",font=f,fill=255)
small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",17)
d.text((62,482),"НҮҮЛГЭН ШИЛЖҮҮЛЭХ ТӨЛӨВЛӨГӨӨ",font=small,fill=255)
for i in range(1,12): d.line((i*W/12,0,i*W/12,H),fill=16)
for i in range(1,6): d.line((0,i*H/6,W,i*H/6),fill=16)
worn = np.clip(.62+.4*n(3)+.35*n(20),0,1); a = np.asarray(ink)/255.*worn
p = p*(1-a[...,None]*.30)+np.array([168,166,158.])*a[...,None]*.30
# Folds, then damp from the top, with a tide line.
for c in (W/3,2*W/3): p *= (1-.24*np.exp(-((x-c-2*n(40))/2.2)**2)+.10*np.exp(-((x-c-5)/3.)**2))[...,None]
p *= (1-.22*np.exp(-((y-H/2-2*n(40))/2.2)**2)+.09*np.exp(-((y-H/2-5)/3.)**2))[...,None]
level = 96+70*n(80)+16*n(16)-y; wet = np.clip(level/6.,0,1); p *= (1-.16*wet-.16*np.exp(-(level/5.)**2))[...,None]
ring = np.hypot(x-1290,y-560); t = np.arctan2(y-560,x-1290)
p *= (1-(.20*np.exp(-((ring-74-1.5*n(30))/4.)**2)*(.6+.4*np.sin(t*2+1)))[...,None]*np.array([.7,.9,1.2]))
edge = np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))+4*n(5)+3*n(1.6)
p *= (.72+.28*np.clip(edge/70.,0,1))[...,None]
m = np.clip((edge-7)/2.,0,1)*np.clip((np.hypot(x-W,y)-58-6*n(7))/2.,0,1)
Image.fromarray(np.dstack([np.clip(p,0,255),m*255]).astype(np.uint8),"RGBA").save(OUT,quality=88,method=6)
