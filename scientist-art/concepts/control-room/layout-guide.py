# Layout guide for the control room (not art). Same canvas, floor and actor scale as the
# approved ward and workshop backgrounds, so the painting drops straight into Godot.
import sys
from PIL import Image, ImageDraw, ImageFont
ROOT = sys.argv[1]; OUT = sys.argv[2]
W, H, FLOOR = 1877, 838, 712
BG, WALL, MASS, LINE, NOTE, WARM, COLD = (10,13,22), (34,42,60), (6,7,12), (120,140,170), (190,200,215), (233,180,110), (150,190,215)
img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)
f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 22)
fs = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
def label(xy, text, fill=NOTE, font=f): d.text(xy, text, fill=fill, font=font)
# Back wall band and black ceiling / foreground floor masses like room-v1 and ward-ab-v2
d.rectangle([0,150,W,FLOOR], fill=WALL)
d.rectangle([0,0,W,150], fill=MASS)
d.rectangle([0,FLOOR,W,H], fill=MASS)
d.line([0,FLOOR,W,FLOOR], fill=LINE, width=3)
label((20,FLOOR+14), "Шалны шугам y=712 (тасаг, багажийн өрөөтэй ижил)", font=fs)
# Entrance door on the left, same size as the workshop doors
d.rectangle([110,310,290,FLOOR], outline=LINE, width=4)
label((95,270), "Орох хаалга (шат руу)")
# Ceiling lamp, cold
d.rectangle([700,190,1000,205], outline=COLD, width=3)
label((705,160), "Таазны хүйтэн гэрэл (сул)", COLD, fs)
# Monitor wall above the desk. The Camera 03 screen sits on the desk, larger, the only one lit.
for i in range(4):
    x0 = 660+i*160
    d.rectangle([x0,300,x0+140,385], outline=LINE, width=2)
for x0 in (660, 1140):
    d.rectangle([x0,405,x0+140,490], outline=LINE, width=2)
label((650,265), "CRT дэлгэцийн хана — ихэнх нь унтарсан")
d.rectangle([830,405,1110,575], outline=COLD, width=5)
d.rectangle([845,420,1095,560], fill=(28,48,62))
label((848,470), "Камер 03 · асаалттай", COLD, fs)
label((848,494), "ганц дэлгэц, гол гэрэл", COLD, fs)
d.rectangle([600,590,1340,612], outline=LINE, width=3)
d.line([620,612,620,FLOOR], fill=LINE, width=3); d.line([1320,612,1320,FLOOR], fill=LINE, width=3)
label((640,622), "Удирдлагын ширээ (өндөр ~ танхимын ширээ)", font=fs)
# Gun spot on the desk, warm edge
d.rectangle([1180,575,1255,588], outline=WARM, width=3)
label((1130,548), "Буу · тусдаа PNG", WARM, fs)
# Archive cabinets on the right
for k in range(3):
    x0 = 1430+k*130
    d.rectangle([x0,330,x0+115,FLOOR], outline=LINE, width=3)
    for r in range(4): d.line([x0+10,380+r*85,x0+105,380+r*85], fill=LINE, width=2)
label((1430,290), "Архивын шүүгээ")
# №1 at true game scale from walk.png frame 0 (315 of 846 → 312 of 838)
walk = Image.open(f"{ROOT}/prototype/walk.png").convert("RGBA").crop((0,17,543,704))
s = 312/687; walk = walk.resize((int(543*s), 312))
sil = Image.new("RGBA", walk.size, (0,0,0,0))
sil.paste((95,105,130,255), mask=walk.split()[3])
img.paste(sil, (480-walk.width//2, FLOOR-312), sil)
label((380,FLOOR-345), "№1 · 312 px (тоглоомын хэмжээ)", font=fs)
label((20,20), "Хяналтын өрөө · ЗОХИОМЖИЙН БОГЦ (зураг биш) · 1877×838 · Claude 2026-12-22", NOTE)
label((20,52), "Хажуугаас, нэг давхар, цонхгүй. Хүнгүй дэвсгэр. Бичвэр, шошгыг эцсийн зурагт бүү оруул.", NOTE, fs)
img.save(OUT)
