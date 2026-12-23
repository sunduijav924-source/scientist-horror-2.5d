"""What passes between the camera and him: black shapes out of the lamp light, and the painted
pipe that falls in the duct (Claude, 2026-12-24, trial). Usage: python3 front.py"""
import sys, pathlib
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"long-rooms"))
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as blur
from build_rooms import ROOT, H
from brush import fray, hairs, wobble, Wall
import props
from props import Prop, INK, DARK, MID, FACE, LIT, PALE
CLOSE = ROOT/"rooms/close"

def save(name, m, seed, rim=(30,40,64)):
    """Black, with one thin half-dry edge of the wall's blue on the side of the light."""
    h,w = m.shape; a = wobble((m*255)[...,None].repeat(3,2),seed,2.6)[...,0]/255.; a = fray(a,87,34,seed,1.7)
    # Hairs run down the shape. The outer ones miss the wall here and there.
    a = np.clip((blur(a,3.4)+.15*hairs(h,w,88,seed+1,1.5,150)-.46)*4.2,0,1)
    edge = np.clip(a-np.roll(a,5,1),0,1)*np.clip(hairs(h,w,87,seed+2,1.4,120)-.2,0,1)
    rgb = np.array([5.,6.,9.])+edge[...,None]*np.array(rim)
    Image.fromarray(np.dstack([rgb,a*255]).clip(0,255).astype("uint8")).save(CLOSE/(name+".webp"),quality=88,alpha_quality=90,method=6)

def draw(w): im = Image.new("L",(w,H),0); return im,ImageDraw.Draw(im)

def cables():
    """A bundle pulled out of the ceiling, down to the floor."""
    im,d = draw(260); r = np.random.default_rng(3); y = np.linspace(-10,H+10,60)
    for i in range(6):
        x = 92+i*13+r.uniform(8,20)*np.sin(y/r.uniform(120,210)+i)+10*np.cos(y/90.+i*2); d.line(list(zip(x,y)),fill=255,width=int(r.uniform(9,17)))
    for q in (170,470,690): d.rectangle((78,q,182,q+24),fill=255)
    y = np.linspace(0,330,30); d.line(list(zip(60+34*np.sin(y/110.),y)),fill=255,width=8); d.polygon([(66,326),(86,322),(80,352),(66,350)],fill=255)
    save("front_cables",np.asarray(im)/255.,11)

def column():
    """Riveted iron."""
    im,d = draw(260); d.rectangle((70,-5,190,H+5),fill=255)
    d.polygon([(26,-5),(234,-5),(190,150),(70,150)],fill=255); d.polygon([(70,700),(190,700),(222,H+5),(38,H+5)],fill=255)
    for y in range(190,690,62): d.ellipse((60,y,80,y+20),fill=255); d.ellipse((180,y,200,y+20),fill=255)
    save("front_column",np.asarray(im)/255.,21)

def pipe():
    """A cold pipe with flanges and a wheel."""
    im,d = draw(260); d.rectangle((92,-5,168,H+5),fill=255)
    for y in (90,398,640): d.rectangle((72,y,188,y+34),fill=255)
    d.rectangle((160,505,214,521),fill=255); d.ellipse((204,462,226,564),fill=255); d.rectangle((40,250,96,268),fill=255); d.rectangle((40,-5,58,268),fill=255)
    save("front_pipe",np.asarray(im)/255.,31)

def fallen():
    """The length of duct that comes down: 170 wide, hung from the ceiling by one strap."""
    p = Prop(0,0,220,500,61); D = (13,16,25)
    p.line([(138,350),(148,-5)],INK,20.,0); p.line([(138,350),(148,-5)],MID,11.,0); p.line([(134,350),(144,-5)],LIT,2.2,.3)
    a = [(30,378),(164,338),(180,396),(46,440)]; p.poly([(x+dx,y+dy) for (x,y),(dx,dy) in zip(a,((-6,-6),(6,-7),(7,6),(-6,7)))],INK); p.poly(a,MID)
    p.poly([(38,410),(173,369),(180,396),(46,440)],D); p.sweep(a,FACE,16,6.)
    p.line([(30,378),(164,338)],PALE,4.,.1); p.oval(37,409,14,31,INK); p.oval(38,409,9,25,(8,9,14)); p.line([(28,384),(26,408),(32,432)],LIT,2.6,.1)
    for t in (.3,.62): p.line([(30+134*t,378-40*t),(46+134*t,440-44*t)],INK,6.,0); p.line([(33+134*t,378-40*t),(49+134*t,440-44*t)],LIT,1.8,.2)
    p.line([(52,436),(44,470),(50,492)],INK,8.,0); p.line([(52,436),(44,470),(50,492)],DARK,4.,0)
    im = np.asarray(p.im.resize((p.w,p.h),Image.BOX)).astype(float); im[...,:3] *= im[...,3:]/255.; im = wobble(im,7,1.5)
    k = im[...,3]; n = hairs(p.h,p.w,16,9,1.4,70); rgb = im[...,:3]/np.maximum(k/255.,.02)[...,None]*(1-.22*np.clip(n,0,1))[...,None]
    Image.fromarray(np.dstack([rgb,np.clip((k/255.+.10*n-.4)*4,0,1)*(k > 5)*255]).clip(0,255).astype("uint8")).save(CLOSE/"duct_pipe.webp",quality=92,method=6)

if __name__ == "__main__":
    cables(); column(); pipe(); fallen()
