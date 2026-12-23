extends RefCounted
## Camera 03's reel has to be wound to the minute of the accident (Claude, 2026-12-24).
## The switch room log gives the hall's time, 02:12. The clock room shows that the camera runs
## seven minutes behind. The little picture follows the hand, so a guess is never blind.
const PANEL := preload("res://rooms/close/deck.webp")
const REEL := preload("res://rooms/close/reel.png")
const HALL := preload("res://hall.png")
const STAFF := preload("res://camera/colleagues.png")
const CUTS := [0,315,606,903,1187,1536]
const MINUTE := 125  # 02:05 by the camera
const GLASS := Rect2(742,128,376,252)
const AMBER := Color("f0b45e")
var digits := [0,0,0,0]
var slot := 0
var open := false
var cued := false
var message := ""
var turn := 0.
var time := 0.
var spent := 0.

func reset():
	digits = [0,0,0,0]
	slot = 0
	open = false
	cued = false
	message = ""
	turn = 0.
	spent = 0.

func begin():
	open = true
	message = "Долоо дахь хүн орж ирсэн минут руу эргүүл."

func minute() -> int:
	return (digits[0]*10+digits[1])*60+digits[2]*10+digits[3]

func advance(delta: float):
	time += delta
	var before := spent
	spent += delta
	# Somebody who left the log two floors below should not have to walk back for it.
	if before < 70. and spent >= 70.: message = "Танхимын бүртгэл: 02:12. Камер долоон минут хоцордог."
	turn = lerpf(turn,minute()*.21,1.-exp(-5.*delta))

func step(by: int):
	digits[slot] = posmod(digits[slot]+by,[3,10,6,10][slot])

func key(game, code: Key):
	match code:
		KEY_ESCAPE: open = false
		KEY_LEFT, KEY_A: slot = posmod(slot-1,4)
		KEY_RIGHT, KEY_D: slot = posmod(slot+1,4)
		KEY_UP, KEY_W: step(1)
		KEY_DOWN, KEY_S: step(-1)
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: play(game)
		_:
			var n: int = code-KEY_0
			if n >= 0 and n < [3,10,6,10][slot]:
				digits[slot] = n
				slot = mini(3,slot+1)

func play(game):
	var at := minute()
	if at == MINUTE:
		cued = true
		open = false
		game.open_recording()
	elif at == MINUTE+7: message = "Дүрс алга. Камерын цаг танхимынхаас зөрдөг."
	elif at < MINUTE-2: message = "Танхимд бүгд ажиллаж байна. Эрт байна."
	elif at < MINUTE: message = "Машин асаж байна. Хаалгаар хэн ч ороогүй байна."
	elif at < MINUTE+6: message = "Утаа, цагаан гэрэл. Оройтсон байна."
	else: message = "Дүрс алга. Бичлэг тасарсан байна."

func paint(game):
	var ui: Node2D = game.ui
	ui.draw_rect(Rect2(0,0,1860,846),Color.BLACK)
	ui.draw_texture_rect(PANEL,Rect2(0,0,1860,846),false)
	for x in [530.,1330.]:
		ui.draw_set_transform(Vector2(x,292),turn)
		ui.draw_texture_rect(REEL,Rect2(-172,-172,344,344),false)
	ui.draw_set_transform(Vector2.ZERO)
	paint_glass(ui)
	for i in 4:
		var box := Rect2(676.+i*128.+(24. if i > 1 else 0.)-12.,584,100,106)
		if i == slot: ui.draw_rect(Rect2(box.position.x+14,694,72,3),AMBER)
		ui.draw_string(game.prompt.face,box.position+Vector2(0,90),str(digits[i]),HORIZONTAL_ALIGNMENT_CENTER,100,92,Color(AMBER,1. if i == slot else .72))
	for y in [620.,658.]: ui.draw_rect(Rect2(925,y,9,9),Color(AMBER,.72))
	ui.draw_string(game.prompt.face,Vector2(0,762),message,HORIZONTAL_ALIGNMENT_CENTER,1860,25,game.prompt.TYPE)
	ui.draw_string(game.prompt.face,Vector2(0,824),"← →   Сонгох          ↑ ↓   Цаг          E   Тоглуулах          Esc   Буцах",HORIZONTAL_ALIGNMENT_CENTER,1860,22,Color(game.prompt.TYPE,.8))

func paint_glass(ui: Node2D):
	## What the camera saw at this minute, small and poor.
	var at := minute()
	ui.draw_rect(GLASS.grow(9.),Color("05070c"))
	ui.draw_rect(GLASS,Color("0c1a22"))
	if at < MINUTE:
		var lit := at >= MINUTE-2
		ui.draw_texture_rect_region(HALL,GLASS,Rect2(700,200,760,510),Color(.62,.9,.95) if lit else Color(.34,.5,.56))
		for i in 5:
			var cell := Rect2(CUTS[i],0,CUTS[i+1]-CUTS[i],538)
			ui.draw_texture_rect_region(STAFF,Rect2(GLASS.position.x+14+i*70,GLASS.end.y-148,cell.size.x*.26,140),cell,Color(.6,.86,.9))
	elif at < MINUTE+6:
		ui.draw_rect(GLASS,Color(.62,.8,.84,.55-.07*(at-MINUTE)))
	# The same grain for a sixteenth of a second, so it reads as film and not as noise.
	var seed_at := floori(time*16.)
	var rough := .9 if at >= MINUTE else .35
	for i in 90:
		var p := Vector2(fposmod(sin(i*12.9+seed_at*3.1)*4375.5,1.),fposmod(sin(i*7.7+seed_at*5.3)*2917.3,1.))
		ui.draw_rect(Rect2(GLASS.position+p*(GLASS.size-Vector2(34,3)),Vector2(8+i%26,2)),Color(.7,.92,.96,.16*rough))
	for y in range(0,int(GLASS.size.y),4): ui.draw_line(GLASS.position+Vector2(0,y),GLASS.position+Vector2(GLASS.size.x,y),Color(0,0,0,.28),1.5)
	ui.draw_rect(GLASS,Color("44506c"),false,3.)
