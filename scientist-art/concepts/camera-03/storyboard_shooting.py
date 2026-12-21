# Claude, 2026-12-22: storyboard for the shooting version of Camera 03.
# Built only from approved art already in the repo (hall.png, team.png, colleagues.png,
# actors.png, walk.png) and the two existing recording stills. The pistol and muzzle
# flash are placeholders drawn in code. Layout follows prototype/camera/security_camera.gd.
# Run from the repo root: python3 -I scientist-art/concepts/camera-03/storyboard_shooting.py
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

P = "prototype/"
OUT = "scientist-art/concepts/camera-03/"
ROOM = Image.open(P+"hall.png").convert("RGBA")
TEAM = Image.open(P+"team.png").convert("RGBA")
STAFF = Image.open(P+"camera/colleagues.png").convert("RGBA")
ACTORS = Image.open(P+"camera/actors.png").convert("RGBA")
WALK = Image.open(P+"walk.png").convert("RGBA")
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

# From hall.gd / security_camera.gd
MEMBERS = [  # cell in team.png, floor anchor, width, badge column
    ((32,88,960,184),(183,732),318,0), ((200,300,732,380),(706,718),248,1),
    ((72,1155,740,370),(1590,735),254,4), ((82,925,824,214),(449,776),273,3),
    ((27,720,966,177),(1150,779),331,2)]
STAFF_X = [183,1370,1680,387,1117]
STAFF_SCALE = [.65,.63,.64,.69,.69]
STAFF_CUTS = [0,315,606,903,1187,1536]
STAFF_FEET = [(155,517),(473,517),(766,517),(1045,517),(1350,520)]
FLINCH_FEET = [(163,989),(477,989),(751,989),(1040,989),(1335,989)]
PIVOTS = [(184,477),(511,477),(959,477),(1313,477),(168,993),(531,993),(918,993),(1328,993)]
NO2_X = 869  # where №2 pressed the button in the current take

def cel(canvas, sheet, region, pivot, feet, scale, flip=False, light=1.0):
    x0,y0,x1,y1 = region
    part = sheet.crop(region)
    if light != 1.0:
        a = np.asarray(part).astype(float); a[...,:3] *= light
        part = Image.fromarray(np.clip(a,0,255).astype(np.uint8))
    w, h = int(part.width*scale), int(part.height*scale)
    part = part.resize((max(w,1),max(h,1)), Image.LANCZOS)
    ox, oy = (pivot[0]-x0)*scale, (pivot[1]-y0)*scale
    if flip:
        part = part.transpose(Image.FLIP_LEFT_RIGHT); ox = w-ox
    shadow = Image.new("RGBA", canvas.size, (0,0,0,0))
    ImageDraw.Draw(shadow).ellipse([feet[0]-58,feet[1]-8,feet[0]+58,feet[1]+8], fill=(6,9,19,200))
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(part, (int(feet[0]-ox), int(feet[1]-oy)))

def staff(canvas, i, pose):
    cell, anchor, width, c = MEMBERS[i]
    if pose == "down":
        x, y, w, h = cell
        height = int(h*width/w)
        body = TEAM.crop((x,y,x+w,y+h)).resize((int(width),height), Image.LANCZOS)
        canvas.alpha_composite(body, (int(anchor[0]-width/2), int(anchor[1]-height)))
        return
    recoil = pose == "flinch"
    region = (STAFF_CUTS[c], 538 if recoil else 0, STAFF_CUTS[c+1], 1024 if recoil else 538)
    pivot = FLINCH_FEET[c] if recoil else STAFF_FEET[c]
    cel(canvas, STAFF, region, pivot, (STAFF_X[i], anchor[1]), STAFF_SCALE[i], flip=c==1,
        light=[.87,1.17,.94,1.04,1.19][i])

def actor(canvas, index, x, facing):
    region = (index%4*384, 512 if index>=4 else 0, index%4*384+384, 1024 if index>=4 else 512)
    cel(canvas, ACTORS, region, PIVOTS[index], (x,742), .717 if index<4 else .695, flip=facing<0, light=1.24)

def first(canvas, x, facing=1):
    cel(canvas, WALK, (0,17,543,704), (271,704), (x,742), 315/687, flip=facing<0)

def glass(canvas):
    l = Image.new("RGBA", canvas.size, (0,0,0,0)); d = ImageDraw.Draw(l)
    d.rectangle([467,0,707,735], fill=(38,76,110,26))
    for (a,b,w,c) in [((468,0),(465,738),13,(6,9,19,255)), ((707,0),(705,735),2,(97,118,138,107)),
                      ((466,228),(707,226),9,(6,9,19,255)), ((466,730),(708,728),14,(6,9,19,255))]:
        d.line([a,b], fill=c, width=w)
    canvas.alpha_composite(l)

def pistol(canvas, x, facing, flash=False):
    """Placeholder pistol in №2's extended fist (actors.png cel E), plus a muzzle flash."""
    fx, fy = x + 130*facing, 742-268
    s = facing
    body = [(fx-6*s,fy-10),(fx+34*s,fy-10),(fx+34*s,fy-2),(fx+6*s,fy-2),(fx+2*s,fy+12),(fx-8*s,fy+12)]
    l = Image.new("RGBA", canvas.size, (0,0,0,0)); d = ImageDraw.Draw(l)
    d.polygon(body, fill=(8,9,12,255))
    d.line([(fx-4*s,fy-11),(fx+33*s,fy-11)], fill=(120,130,140,160), width=1)
    canvas.alpha_composite(l)
    if flash:
        tip = (fx+40*s, fy-6)
        g = Image.new("RGBA", canvas.size, (0,0,0,0)); d = ImageDraw.Draw(g)
        d.ellipse([tip[0]-60,tip[1]-60,tip[0]+60,tip[1]+60], fill=(255,236,190,120))
        g = g.filter(ImageFilter.GaussianBlur(22)); canvas.alpha_composite(g)
        l = Image.new("RGBA", canvas.size, (0,0,0,0)); d = ImageDraw.Draw(l)
        d.polygon([(tip[0]-4*s,tip[1]-7),(tip[0]+42*s,tip[1]),(tip[0]-4*s,tip[1]+7)], fill=(255,246,220,255))
        d.polygon([(tip[0],tip[1]-16),(tip[0]+16*s,tip[1]),(tip[0],tip[1]+16)], fill=(255,230,170,220))
        canvas.alpha_composite(l)

def tape(frame, stamp):
    """The recording look of the existing stills: cold monochrome, scan lines, OSD."""
    g = np.asarray(frame.convert("L")).astype(float)/255
    g = np.clip(g*.82, 0, 1)  # match the darker exposure of push.png / after.png
    rgb = np.stack([g*190+14, g*205+18, g*212+26], -1)
    rgb[::3] *= .8
    h, w = g.shape; yy, xx = np.mgrid[0:h,0:w]
    rgb *= np.clip(1.15 - (((xx-w/2)/(w/2))**2 + ((yy-h/2)/(h/2))**2)*.35, .35, 1)[...,None]
    img = Image.fromarray(np.clip(rgb,0,255).astype(np.uint8)).resize((1318,600), Image.LANCZOS)
    d = ImageDraw.Draw(img); f = ImageFont.truetype(MONO, 19)
    d.ellipse([62,49,72,59], fill=(200,40,30)); d.text((86,44),"КАМЕР   03", fill=(210,214,210), font=f)
    d.text((1098,44), stamp, fill=(210,214,210), font=f)
    return img

def scene(no2_pose, no2_facing, flash, staff_poses, first_pose):
    c = ROOM.copy()
    for i in range(5): staff(c, i, staff_poses[i])
    glass(c)
    if first_pose == "stumble": actor(c, 7, 560, 1)
    else: first(c, 590, 1)
    actor(c, no2_pose, NO2_X, no2_facing)
    if no2_pose == 4: pistol(c, NO2_X, no2_facing, flash)
    return c

panels = [
    (Image.open(OUT+"push.png").convert("RGB"), "1 · 02:17:18 · №2 №1-ийг шилэн хаалтын цаана түлхэнэ", "Одоогийн бичлэгээс. Бусад нь амьд."),
    (tape(scene(4, 1, True, ["stand","flinch","flinch","stand","flinch"], "stumble"), "02: 17: 19: 02"),
        "2 · №2 буугаа өргөж баруун талынхныг буудна", "Шилэн хаалтын цаана №1 ухарна. Баруун гурав цочиж унана."),
    (tape(scene(4, -1, True, ["flinch","down","down","flinch","down"], "stand"), "02: 17: 20: 11"),
        "3 · Эргэж зүүн талын хоёрыг буудна", "Буун дуу, гялбаа. №1 шилний цаана."),
    (tape(scene(4, -1, False, ["down"]*5, "stand"), "02: 17: 21: 06"),
        "4 · №1 рүү онилоод тээнэгэлзэнэ", "Ганц энэ мөчид бууг буудахгүй. Gameplay-ийн сэжүүр."),
    (Image.open(OUT+"after.png").convert("RGB"), "5 · 02:17:22 · Буугаа буулгаад №1-тэй нүүр тулна", "Одоогийн бичлэгээс. Дараа нь дэлбэрэлт."),
]

PW, PH, CAP = 900, 410, 78
sheet = Image.new("RGB", (PW*2+30, (PH+CAP)*3+90), (14,16,22))
d = ImageDraw.Draw(sheet)
ft = ImageFont.truetype(SANS, 30); fc = ImageFont.truetype(SANS, 22); fs = ImageFont.truetype(SANS, 17)
d.text((14,18), "Камер 03 · буудах хувилбар · раскадровка v1 · Claude 2026-12-22 (батлагдаагүй)", fill=(225,228,232), font=ft)
for k, (img, title, note) in enumerate(panels):
    col, row = k%2, k//2
    x, y = 10 + col*(PW+10), 70 + row*(PH+CAP)
    sheet.paste(img.resize((PW,PH), Image.LANCZOS), (x,y))
    d.text((x+4,y+PH+8), title, fill=(232,200,140), font=fc)
    d.text((x+4,y+PH+40), note, fill=(185,192,200), font=fs)
x, y = 10 + PW + 10, 70 + 2*(PH+CAP)
legend = ["Түр дүрслэл:",
          "· Буу, гялбааг кодоор зурсан. ChatGPT-ээс №2-ын онилсон",
          "  3 кадр, багийн унах 2 кадр хэрэгтэй (ART_REQUESTS #4).",
          "· 2–4-р самбар нь одоогийн actors.png, colleagues.png,",
          "  team.png-ийг ашигласан. Байрлал security_camera.gd-тэй ижил.",
          "· Цус, шарх оруулаагүй. Хэрэглэгч шийднэ.",
          "· Дараалал: түлхэх → баруун → зүүн → №1 өмнө зогсох.",
          "  №1-ийг шилэн хаалт хамгаалж үлдэнэ."]
for i, line in enumerate(legend):
    d.text((x+14, y+14+i*34), line, fill=(200,206,214), font=fc if i == 0 else fs)
sheet.save(OUT+"shooting-storyboard-v1.png")
for k in (1,2,3):
    panels[k][0].save(OUT+f"shooting-panel-{k+1}.png")
print("ok")
