extends RefCounted
## The archive every official paper talks about (Claude, 2026-12-24). One wheel holds a card for
## everyone the project ever used, and it still turns. The lock of the office behind it opens
## for whoever knows where the five of them stood that night: he has to put them back.
const WHEEL := preload("res://rooms/close/wheel.png")
const BOARD := preload("res://rooms/close/board.webp")
const STAFF := preload("res://camera/colleagues.png")
const CUTS := [0,315,606,903,1187,1536]
const NAMES := ["Барсболд","Жаргалцэцэг","Мөнгөнцоож","Мишээл","Сундуйжав"]
## Left to right, as Camera 03 shows them (camera/security_camera.gd, STAFF_X).
const RIGHT := [0,3,2,1,4]
const FEET := [330.,630.,930.,1230.,1470.]
const GROUND := 676.
const HUB := Vector2(960,400)
const TALL := .74
const AMBER := Color("ffc26a")
const FIRST := [2,4,0,1,3]
var order := FIRST.duplicate()
var slot := 0
var held := false
var open := false
var solved := false
var time := 0.
var spent := 0.  # time at the board, for a hint

func reset():
	order = FIRST.duplicate()
	slot = 0
	held = false
	open = false
	solved = false
	spent = 0.

func finish():
	solved = true
	order = RIGHT.duplicate()

func advance(delta: float):
	time += delta
	if open and not solved: spent += delta

func move(by: int):
	var next := clampi(slot+by,0,4)
	if held and next != slot:
		var one = order[slot]
		order[slot] = order[next]
		order[next] = one
	slot = next

func key(game, code: Key):
	match code:
		KEY_ESCAPE:
			open = false
			held = false
		KEY_LEFT, KEY_A: move(-1)
		KEY_RIGHT, KEY_D: move(1)
		KEY_E, KEY_SPACE, KEY_ENTER:
			held = not held
			if not held and order == RIGHT:
				solved = true
				open = false
				game.front.pass_by()
				game.subtitle.say("Тав нь байрандаа. Би энд, тэдний дунд байсан.",4.5)

func input(game):
	var x: float = game.x
	if game.at_end():
		if solved: game.set_room(game.OFFICE,290)
		else: game.subtitle.say("Түгжээ самбартай холбоотой. Тав нь байрандаа алга.",4.)
	elif x <= 250.: game.upper.go(game,game.CHRONO,9999,-1)
	elif absf(x-455.) <= 105.: game.papers.read("places")
	elif absf(x-HUB.x) <= 240.: game.papers.read("file17")
	elif absf(x-1770.) <= 270. and not solved:
		open = true
		held = false

func prompts(game, at: Vector2):
	var x: float = game.x
	if game.at_end(): game.prompt.show_at(at,"Ажлын өрөө" if solved else "Түгжээтэй")
	elif x <= 250.: game.prompt.show_at(at,"Цагийн өрөө")
	elif absf(x-455.) <= 105.: game.show_item_hint(Vector2(455,460),"Хуудас унших")
	elif absf(x-HUB.x) <= 240.: game.show_item_hint(HUB,"№17-гийн хэрэг")
	elif absf(x-1770.) <= 270. and not solved: game.prompt.show_at(at,"Байрлалыг сэргээх")

func paint_room(game):
	# It turns by a card at a time, and rests in between.
	var step := floorf(time/1.6)+smoothstep(.72,1.,fposmod(time/1.6,1.))
	game.draw_circle(HUB+Vector2(9,14),304.,Color(0,0,0,.32),true,-1.,true)
	game.draw_set_transform(HUB,step*PI/18.)
	game.draw_texture_rect(WHEEL,Rect2(-320,-320,640,640),false,Color(1.08,1.06,1.04))
	game.draw_set_transform(Vector2.ZERO)
	for i in 5:
		var c: int = order[i]
		var cell := Rect2(CUTS[c],0,CUTS[c+1]-CUTS[c],520)
		var size := cell.size*.26
		game.draw_texture_rect_region(STAFF,Rect2(Vector2(1560.+i*98.-size.x*.5,536.-size.y),size),cell,Color(.62,.74,.98,.9) if not solved else Color(1.1,.98,.82))
	var lamp := Vector2(2530,322)
	var tint := Color("5fd08a") if solved else Color("d9463c")
	for k in range(7,0,-1): game.draw_circle(lamp,k*6.,Color(tint,.03))
	game.draw_circle(lamp,4.5,tint)

func paint_close(game):
	var ui: Node2D = game.ui
	ui.draw_rect(Rect2(0,0,1860,846),Color.BLACK)
	ui.draw_texture_rect(BOARD,Rect2(0,0,1860,846),false)
	for i in 5:
		var c: int = order[i]
		var on := i == slot
		var feet := Vector2(FEET[i],GROUND-(22. if on and held else 0.))
		var cell := Rect2(CUTS[c],0,CUTS[c+1]-CUTS[c],520)
		var size := cell.size*TALL
		ui.draw_set_transform(Vector2(FEET[i],GROUND),0,Vector2(92,13))
		ui.draw_circle(Vector2.ZERO,1.,Color(.03,.05,.1,.55 if not (on and held) else .3),true,-1.,true)
		ui.draw_set_transform(Vector2.ZERO)
		ui.draw_texture_rect_region(STAFF,Rect2(feet-Vector2(size.x*.5,size.y-4.),size),cell,Color(1.25,1.12,.95) if on else Color(.72,.82,1.05))
		ui.draw_string_outline(game.prompt.face,Vector2(FEET[i]-150,GROUND+48),NAMES[c],HORIZONTAL_ALIGNMENT_CENTER,300,23,6,Color("0c1420"))
		ui.draw_string(game.prompt.face,Vector2(FEET[i]-150,GROUND+48),NAMES[c],HORIZONTAL_ALIGNMENT_CENTER,300,23,AMBER if on else game.prompt.TYPE)
		if on: ui.draw_line(Vector2(FEET[i]-52,GROUND+62),Vector2(FEET[i]+52,GROUND+62),AMBER,3.,true)
	var hint := "Мөнгөнцоож машины яг урд зогссон." if spent > 75. else "Тэр шөнө хэн хаана зогссон бэ?"
	ui.draw_string(game.prompt.face,Vector2(0,62),hint,HORIZONTAL_ALIGNMENT_CENTER,1860,25,game.prompt.TYPE)
	ui.draw_string(game.prompt.face,Vector2(0,818),"← →   %s          E   %s          Esc   Буцах" % (["Зөөх","Тавих"] if held else ["Сонгох","Өргөх"]),HORIZONTAL_ALIGNMENT_CENTER,1860,22,game.prompt.TYPE)
