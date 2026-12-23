extends RefCounted
## The clock room (Claude, 2026-12-24). Three pendulums hang from the same beam as the master
## clock. Hang each bob at the right height and the beam pulls it into step. When all of them
## beat together the magnetic lock lets go, and the board shows how far Camera 03 is behind.
const CLOSE := preload("res://rooms/close/chrono.webp")
const BOB := preload("res://rooms/close/bob.png")
const CASES := [660.,1040.,1420.,1800.]
const BAYS := [330.,750.,1150.,1550.]
const RIGHT := [1,4,2]
const BOARD := Rect2(2090,370,160,66)
const BEAT := PI  # the master swings once in two seconds
const SWING := .17
const HOLD := 1.6
const BRASS := Color("e6b56e")
var hung := [3,1,4]
var phase := [0.,1.1,2.6,4.3]
var chosen := 0
var open := false
var solved := false
var steady := 0.
var spent := 0.

func reset():
	hung = [3,1,4]
	phase = [0.,1.1,2.6,4.3]
	chosen = 0
	open = false
	solved = false
	steady = 0.
	spent = 0.

func finish():
	solved = true
	hung = RIGHT.duplicate()
	for i in 4: phase[i] = phase[0]

func apart(i: int) -> float:
	return wrapf(phase[i+1]-phase[0],-PI,PI)

func locked(i: int) -> bool:
	return hung[i] == RIGHT[i] and absf(apart(i)) < .14

func advance(game, delta: float):
	phase[0] += BEAT*delta
	var together := true
	if open: spent += delta
	for i in 3:
		# A lower bob is a slower one. At the right height the beam does the rest.
		phase[i+1] += BEAT*(1.-.13*(hung[i]-RIGHT[i]))*delta
		if hung[i] == RIGHT[i]: phase[i+1] = phase[0]+apart(i)*exp(-1.25*delta)
		if not locked(i): together = false
	steady = steady+delta if together else 0.
	if steady > HOLD and not solved:
		solved = true
		open = false
		game.subtitle.say("Нэг цохилтод орлоо. Түгжээ тайлагдав.",4.)

func key(code: Key):
	match code:
		KEY_ESCAPE, KEY_E, KEY_SPACE: open = false
		KEY_LEFT, KEY_A: chosen = posmod(chosen-1,3)
		KEY_RIGHT, KEY_D: chosen = posmod(chosen+1,3)
		KEY_UP, KEY_W: hung[chosen] = maxi(0,hung[chosen]-1)
		KEY_DOWN, KEY_S: hung[chosen] = mini(4,hung[chosen]+1)

func input(game):
	## E in this room.
	var x: float = game.x
	if game.at_end():
		if solved: game.set_room(game.ARCHIVE,290)
		else: game.subtitle.say("Соронзон түгжээ. Цагууд зөрсөн үед нээгдэхгүй.",4.)
	elif x <= 250.: game.upper.go(game,game.CANTEEN,9999,-1)
	elif solved and absf(x-2170.) <= 120.: game.subtitle.say("Камер 03-ын цаг долоон минутаар хоцорч явна.",4.)
	elif not solved and x >= 560. and x <= 1930.:
		chosen = 0
		for i in 3:
			if absf(x-CASES[i+1]) < absf(x-CASES[chosen+1]): chosen = i
		open = true

func prompts(game, at: Vector2):
	var x: float = game.x
	if game.at_end(): game.prompt.show_at(at,"Архив" if solved else "Түгжээтэй")
	elif x <= 250.: game.prompt.show_at(at,"Хоолны газар")
	elif solved and absf(x-2170.) <= 120.: game.show_item_hint(Vector2(2170,440),"Самбар харах")
	elif not solved and x >= 560. and x <= 1930.: game.prompt.show_at(at,"Дүүжин тааруулах")

func swing(canvas: Node2D, pivot: Vector2, i: int, long: float, size: float, light: float):
	var a: float = SWING*sin(phase[i])
	var at := pivot+Vector2(sin(a),cos(a))*long
	var ink := Color("05070c")
	canvas.draw_line(pivot,at,ink,size*.13,true)
	canvas.draw_line(pivot,at,Color("7f8fb0")*Color(light,light,light),size*.045,true)
	canvas.draw_circle(pivot,size*.09,ink,true,-1.,true)
	canvas.draw_circle(pivot,size*.05,Color("aab3c6"),true,-1.,true)
	canvas.draw_circle(at+Vector2(size*.08,size*.11),size*.5,Color(0,0,0,.4),true,-1.,true)
	var tone := Color(1.35,1.18,1.) if i == 0 else Color(.82,.88,1.12)
	if i > 0 and locked(i-1): tone = Color(1.35,1.18,1.)
	canvas.draw_texture_rect(BOB,Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),false,tone*Color(light,light,light))

func paint_room(game):
	for i in 4:
		var pivot := Vector2(CASES[i],402. if i == 0 else 432.)
		swing(game,pivot,i,206. if i == 0 else 142.+15.*hung[i-1],64. if i == 0 else 56.,.8)
	if solved:
		for k in range(7,0,-1): game.draw_rect(BOARD.grow(k*7.),Color(.9,.6,.25,.012))
		game.draw_string(game.prompt.face,BOARD.position+Vector2(0,48),"−00:07",HORIZONTAL_ALIGNMENT_CENTER,BOARD.size.x,40,BRASS)
	var lamp := Vector2(2510,322)
	var tint := Color("5fd08a") if solved else Color("d9463c")
	for k in range(7,0,-1): game.draw_circle(lamp,k*6.,Color(tint,.03))
	game.draw_circle(lamp,4.5,tint)

func paint_close(game):
	var ui: Node2D = game.ui
	ui.draw_rect(Rect2(0,0,1860,846),Color.BLACK)
	ui.draw_texture_rect(CLOSE,Rect2(0,0,1860,846),false)
	for i in 4:
		var pivot := Vector2(BAYS[i],150)
		var long: float = 408. if i == 0 else 322.+34.*hung[i-1]
		swing(ui,pivot,i,long,128.,1.)
		if i > 0:
			# Five holes in the rod's plate show where the bob hangs.
			for n in 5:
				var hole := Vector2(BAYS[i]-122.,150.+322.+34.*n)
				ui.draw_circle(hole,6.,Color("05070c"),true,-1.,true)
				if n == hung[i-1]: ui.draw_circle(hole,4.,BRASS,true,-1.,true)
				else: ui.draw_arc(hole,5.,0,TAU,16,Color("44506c"),1.5,true)
		# A lamp over every bay: it winks at the end of each swing and stays on in step.
		var wink := pow(absf(sin(phase[i])),14.)
		var on: bool = i == 0 or locked(i-1)
		var at := Vector2(BAYS[i]+120.,146.)
		for k in range(6,0,-1): ui.draw_circle(at,k*7.,Color(BRASS,(.05 if on else .022)*(.35+wink)))
		ui.draw_circle(at,6.,BRASS.lerp(Color("2a2018"),0. if on else 1.-wink),true,-1.,true)
	for i in 3:
		var x: float = BAYS[i+1]
		if i == chosen:
			ui.draw_line(Vector2(x-70,776),Vector2(x+70,776),BRASS,3.,true)
			for side in [-1,1]: ui.draw_colored_polygon(PackedVector2Array([Vector2(x+side*88,776),Vector2(x+side*78,770),Vector2(x+side*78,782)]),BRASS)
	if spent > 60.: ui.draw_string(game.prompt.face,Vector2(0,30),"Доогуур дүүжин удаан савлана. Хоцорч байвал өргө.",HORIZONTAL_ALIGNMENT_CENTER,1860,23,game.prompt.TYPE)
	ui.draw_string(game.prompt.face,Vector2(BAYS[0]-160,786),"ЭХ ЦАГ",HORIZONTAL_ALIGNMENT_CENTER,320,22,Color(BRASS,.9))
	ui.draw_string(game.prompt.face,Vector2(0,828),"← →   Сонгох          ↑ ↓   Дүүжинг өргөх, буулгах          Esc   Буцах",HORIZONTAL_ALIGNMENT_CENTER,1860,22,game.prompt.TYPE)
