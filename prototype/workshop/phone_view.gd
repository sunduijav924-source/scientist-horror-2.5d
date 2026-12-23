extends Node2D
## №2's phone, opened after charging in the workshop (Claude, 2026-12-22).
## Art: scientist-art/concepts/device/hand-v1.png. Layout follows device/preview.html.
## The notes are draft text from that preview and are not approved yet.

signal closed

const HAND = preload("res://workshop/phone_hand.png")
const SCALE := 0.57
const ORIGIN := Vector2(560,10)  # top left of the hand image on screen
# Screen inset from preview.html: 5.3% top, 36.8% right, 31% bottom, 18.3% left.
const SCREEN := Rect2(199,77,487,922)
const ENTRIES := [
	["Сүүлчийн галт тэрэг", ["Буудал дээр ээжийг хоёр цаг хүлээлээ. Сүүлчийн галт тэрэг хоосон ирсэн.",
		"Цэргүүд өчигдрөөс хойш нэг л юм асууж байна. Цагийн машин хаана байгаа вэ гэж."]],
	["Хилийн цаана", ["Өнөөдөр дахиад гурван улс дайнд орлоо. Бүгд л машиныг өөрсдийнхөө талд ажиллуулахыг хүсэж байна.",
		"Бид хугацааг буцааж чадвал бүхнийг засна гэж бодсон. Тэд ч бас тэгж бодож."]],
	["Чулуу", ["Машиныг эвдсэн ч чулуу үлдвэл тэд дахиад нэгийг бүтээнэ.",
		"Би танхим руу буцах ёстой."]],
]
const TEXT := Color("d4e2ea")
const DIM := Color("91aaba")
const ACCENT := Color("e9c187")
const RULE := Color("425566")

var charge := 8
var selected := 0
var reading := -1
var read: Array[int] = []
var boot := 9.  # seconds since it was switched on; the first time it takes a moment
const BOOT := 2.2

func done() -> bool:
	return read.size() >= ENTRIES.size()

func _process(delta):
	if visible and boot < BOOT:
		boot += delta
		queue_redraw()
var font: Font

func _ready():
	hide()
	font = ThemeDB.fallback_font
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func open():
	selected = 0
	reading = -1
	show()
	queue_redraw()

func key(code: Key):
	boot = BOOT
	if reading >= 0:
		if code in [KEY_ESCAPE, KEY_BACKSPACE, KEY_LEFT]:
			reading = -1
	elif code == KEY_ESCAPE:
		hide()
		closed.emit()
	elif code in [KEY_UP, KEY_W]:
		selected = posmod(selected-1, ENTRIES.size()+1)
	elif code in [KEY_DOWN, KEY_S]:
		selected = posmod(selected+1, ENTRIES.size()+1)
	elif code in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		reading = selected
		if selected < ENTRIES.size() and not read.has(selected):
			read.append(selected)
	queue_redraw()

func screen() -> Rect2:
	return Rect2(ORIGIN + SCREEN.position*SCALE, SCREEN.size*SCALE)

func _draw():
	draw_rect(Rect2(0,0,1860,846),Color("02050bd0"))
	var hand := Rect2(ORIGIN,HAND.get_size()*SCALE)
	draw_texture_rect(HAND,hand,false)
	# The sleeve is cropped at the art's right and bottom edges. Melt both into the dark.
	var shade := Color("02050b")
	var clear := Color(shade,0)
	fade(Rect2(hand.end.x-120,hand.position.y,120,hand.size.y),[clear,shade,shade,clear])
	fade(Rect2(hand.end.x,hand.position.y,120,hand.size.y),[shade,clear,clear,shade])
	fade(Rect2(hand.position.x,hand.end.y-90,hand.size.x+120,90),[clear,clear,shade,shade])
	draw_rect(Rect2(0,hand.end.y,1860,846-hand.end.y),shade)
	var area := screen().grow_individual(-16,-30,-16,-22)
	var left := area.position.x
	var width := area.size.x
	var y := area.position.y + 16
	draw_string(font,Vector2(left,y),"ICARUS",HORIZONTAL_ALIGNMENT_LEFT,-1,14,DIM)
	draw_string(font,Vector2(left,y),"Цэнэг %d%%" % charge,HORIZONTAL_ALIGNMENT_RIGHT,width,14,ACCENT)
	if boot < BOOT:
		draw_rect(screen(),Color("05080d"))
		var on := smoothstep(.3,.9,boot)
		draw_string(font,Vector2(left,area.get_center().y),"ICARUS",HORIZONTAL_ALIGNMENT_CENTER,width,30,Color(TEXT,on))
		draw_rect(Rect2(left+40,area.get_center().y+34,width-80,3),Color(RULE,on))
		draw_rect(Rect2(left+40,area.get_center().y+34,(width-80)*smoothstep(.6,2.,boot),3),Color(ACCENT,on))
		return
	y += 48
	if reading < 0:
		draw_string(font,Vector2(left,y),"Тэмдэглэл",HORIZONTAL_ALIGNMENT_LEFT,width,24,TEXT)
		y += 22
		for i in ENTRIES.size() + 1:
			draw_line(Vector2(left,y),Vector2(left+width,y),RULE,1)
			if i == selected:
				draw_rect(Rect2(left,y+1,width,58),Color("a8cce51a"))
			var damaged := i == ENTRIES.size()
			draw_string(font,Vector2(left+4,y+20),"0%d" % (i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,
				ACCENT if i == selected else DIM)
			if read.has(i): draw_string(font,Vector2(left,y+20),"Уншсан",HORIZONTAL_ALIGNMENT_RIGHT,width-4,12,DIM)
			draw_string(font,Vector2(left+4,y+46),"Гэмтсэн файл" if damaged else ENTRIES[i][0],
				HORIZONTAL_ALIGNMENT_LEFT,width-8,19,Color("8594a2") if damaged else TEXT)
			y += 60
		footer(area,"↑ ↓  Сонгох     E  Унших     Esc  Хаах")
	elif reading == ENTRIES.size():
		# It opens by itself later, in the lift (wakeup_first/lift.ogv).
		draw_string(font,Vector2(left,y),"Гэмтсэн файл",HORIZONTAL_ALIGNMENT_LEFT,width,24,TEXT)
		y += 42
		draw_multiline_string(font,Vector2(left,y),"Энэ тэмдэглэл дэлбэрэлтэд гэмтжээ. Сэргээж байна.",HORIZONTAL_ALIGNMENT_LEFT,width,18,-1,DIM)
		y += 82
		draw_rect(Rect2(left,y,width,4),RULE)
		draw_rect(Rect2(left,y,width*.38,4),ACCENT)
		draw_string(font,Vector2(left,y+30),"38%",HORIZONTAL_ALIGNMENT_LEFT,width,16,ACCENT)
		footer(area,"Esc  Буцах","04 / 04")
	else:
		draw_string(font,Vector2(left,y),ENTRIES[reading][0],HORIZONTAL_ALIGNMENT_LEFT,width,24,TEXT)
		y += 42
		for line in ENTRIES[reading][1]:
			draw_multiline_string(font,Vector2(left,y),line,HORIZONTAL_ALIGNMENT_LEFT,width,18,-1,TEXT)
			y += font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,width,18).y + 18
		footer(area,"Esc  Буцах","0%d / 04" % (reading+1))

func footer(area: Rect2, text: String, page := ""):
	var y := area.end.y - 30
	draw_line(Vector2(area.position.x,y),Vector2(area.end.x,y),RULE,1)
	draw_string(font,Vector2(area.position.x,y+24),text,HORIZONTAL_ALIGNMENT_LEFT,area.size.x,14,ACCENT)
	draw_string(font,Vector2(area.position.x,y+24),page,HORIZONTAL_ALIGNMENT_RIGHT,area.size.x,14,DIM)

func fade(rect: Rect2, colors: Array):
	# Corners clockwise from top left.
	draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,
		Vector2(rect.position.x,rect.end.y)]),PackedColorArray(colors))
