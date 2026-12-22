# Claude, 2026-12-23. The staff ages were counted from 2026, but the story happens in the
# 1990s. Moves each birth year back 28 years (events in 1998, ages unchanged) by reusing the
# digits painted on these same five badges. Reads the originals in concepts/icarus and
# writes prototype/badges. Run from the repo root.
import glob, os
import numpy as np
from PIL import Image
SRC, OUT = "scientist-art/concepts/icarus/", "prototype/badges/"
DATES = {"01":"2001.01.18","02":"1998.12.12","03":"1957.12.26","04":"2002.08.24","05":"1994.02.14"}
AGES = {"01":"25","02":"28","03":"69","04":"24","05":"32"}
X0, X1, Y0, Y1 = 822, 1072, 542, 600       # the date
AX0, AX1, AY0, AY1 = 604, 664, 472, 532    # the age
imgs = {os.path.basename(p)[:2]: (os.path.basename(p), np.asarray(Image.open(p).convert("RGB")).astype(float)) for p in sorted(glob.glob(SRC+"*.png"))}

def matte(block):
    lum = block.mean(2); bg = np.percentile(lum, 35); top = np.percentile(lum, 99)
    return np.clip((lum-bg-14)/(top-bg-34), 0, 1)

def glyphs(a, box, text):
    x0,x1,y0,y1 = box; block = a[y0:y1,x0:x1]; m = matte(block)
    ink = (m > .35).sum(0) >= 2; runs = []; start = None
    for i, on in enumerate(list(ink)+[False]):
        if on and start is None: start = i
        if not on and start is not None:
            if i-start >= 3: runs.append((start,i))
            start = None
    assert len(runs) == len(text), (text, runs)
    return [(c, x0+l, x0+r) for c,(l,r) in zip(text,runs)]

bank = {}; places = {}
for k,(name,a) in imgs.items():
    row = glyphs(a,(X0,X1,Y0,Y1),DATES[k]); places[k] = row
    for c,l,r in row:
        if c != ".": bank.setdefault(c,[]).append((a[Y0:Y1,l-2:r+2], matte(a[Y0:Y1,X0:X1])[:,l-2-X0:r+2-X0]))
# There is no 3 in any date. Take it from the age "32" and bring it to the date's height.
def rows(m): r = np.where((m > .4).sum(1) > 1)[0]; return r[0], r[-1]+1
a = imgs["05"][1]; c,l,r = glyphs(a,(AX0,AX1,AY0,AY1),"32")[0]
m3 = matte(a[AY0:AY1,AX0:AX1])[:,l-2-AX0:r+2-AX0]; b3 = a[AY0:AY1,l-2:r+2]
t0,t1 = rows(m3); d0,d1 = rows(bank["2"][0][1]); w = round((r-l+4)*(d1-d0)/(t1-t0))
fit = lambda x: np.asarray(Image.fromarray(np.clip(x,0,255).astype(np.uint8)).resize((w,d1-d0),Image.LANCZOS)).astype(float)
g = np.zeros((Y1-Y0,w,3)); q = np.zeros((Y1-Y0,w)); g[d0:d1] = fit(b3[t0:t1]); q[d0:d1] = fit(m3[t0:t1]*255)/255
bank["3"] = [(g,q)]

for n,(k,(name,a)) in enumerate(imgs.items()):
    out = a.copy(); year = str(int(DATES[k][:4])-28); row = places[k]
    left, stop = row[0][1]-5, row[4][1]-3
    # Clean paint from the empty line above covers the old year.
    h = Y1-Y0; fade = np.minimum(np.minimum(np.arange(h),np.arange(h)[::-1])/6.,1)[:,None]
    side = np.minimum(np.minimum(np.arange(stop-left),np.arange(stop-left)[::-1])/3.,1)[None]
    k_ = (fade*side)[...,None]; out[Y0:Y1,left:stop] = out[Y0:Y1,left:stop]*(1-k_)+a[Y0-h-12:Y1-h-12,left:stop]*k_
    picks = [bank[c][(n+i)%len(bank[c])] for i,c in enumerate(year)]
    ink = sum(p[1].shape[1]-4 for p in picks); gap = (row[3][2]-row[0][1]-ink)/3.
    x = row[0][1]
    for col, al in picks:
        x_ = round(x)-2; al = al[...,None]; w_ = col.shape[1]
        out[Y0:Y1,x_:x_+w_] = out[Y0:Y1,x_:x_+w_]*(1-al)+col*al
        x += w_-4+gap
    Image.fromarray(np.clip(out,0,255).astype(np.uint8)).save(OUT+name)
    print(name, DATES[k], "->", year+DATES[k][4:], "age", AGES[k], "gap %.1f"%gap)
