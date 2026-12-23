extends RefCounted
## Three small scenes that give the two parts one feeling (Claude, 2026-12-23).
## №2 may close a dead man's eyes, and №1 will notice. №1 finds his own signature among
## those who sent №17 in. №1 takes the stone to bring his team back: approved by the user.
const Wakeup := preload("res://wakeup.gd")
const VOW := "Би үүнийг засна."
const VOW_AT := 1.2
const VOW_END := 4.9
const FACE := Vector2(1292,750)
const MUNGUNTSOOJ := 2
const CABINET := Vector2(1470,545)
const STEP := 32.
const TORN := Vector2(224,-64)
const NAMES := ["У. Сундуйжав","О. Жаргалцэцэг","С. Мөнгөнцоож","Ү. Мишээл","Г. Барсболд",""]
const INK := Color("26242a")
const PAPER := Color("bdb8ab")
var eyes_closed := false
var eyes_noticed := false
var form_read := false
var kneeling := -1.
var vow := -1.
var reading := false
var gap := TORN
var joined := 0.

func reset():
	eyes_closed = false
	begin_first()

func begin_first():
	eyes_noticed = false
	form_read = false
	kneeling = -1.
	vow = -1.
	reading = false
	gap = TORN
	joined = 0.

func busy() -> bool:
	return kneeling >= 0. or vow >= 0.

func near_eyes(game) -> bool:
	return game.character == 2 and game.phase == game.EXIT and not game.intro and not eyes_closed \
		and game.badge.collected.has(MUNGUNTSOOJ) and absf(game.x-1240.) <= 90.

func near_form(game) -> bool:
	return game.character == 1 and game.phase == game.CONTROL and game.x >= game.to(1390.)

func close_eyes(game):
	kneeling = 0.
	game.facing = 1
	game.frame = 0
	game.walking = false

func start_vow(game):
	vow = 0.
	game.facing = -1
	game.frame = 0
	game.walking = false

func open_form():
	reading = true

func key(game, code: Key):
	if code in [KEY_ESCAPE, KEY_E, KEY_SPACE]:
		reading = false
		game.subtitle.clear()
	elif gap != Vector2.ZERO:
		match code:
			KEY_LEFT, KEY_A: gap.x -= STEP
			KEY_RIGHT, KEY_D: gap.x += STEP
			KEY_UP, KEY_W: gap.y -= STEP
			KEY_DOWN, KEY_S: gap.y += STEP
		gap = gap.clamp(Vector2(0,-160),Vector2(288,160))
		if gap == Vector2.ZERO:
			joined = 0.
			form_read = true

func advance(game, delta: float) -> bool:
	## True while the scene holds the player still.
	if reading:
		if gap == Vector2.ZERO:
			var before := joined
			joined += delta
			if before < 1.1 and joined >= 1.1:
				game.subtitle.say("Энэ миний гарын үсэг.",4.)
				game.recall.learn("form")
		return true
	if kneeling >= 0.:
		kneeling += delta
		if kneeling >= 2.1:
			kneeling = -1.
			eyes_closed = true
		return true
	if vow >= 0.:
		var before := vow
		vow += delta
		if before < VOW_AT and vow >= VOW_AT: game.subtitle.say(VOW,VOW_END-VOW_AT)
		if vow >= VOW_END:
			vow = -1.
			game.facing = 1
			game.ending.take(game)
		return true
	if game.character == 1 and eyes_closed and not eyes_noticed and game.phase == game.EXIT and not game.intro \
			and game.entry.time == 0. and absf(game.x-1230.) < 110.:
		eyes_noticed = true
		game.subtitle.say("Хэн нэгэн нүдийг нь анижээ.",4.)
	return false

func scribble(game, at: Vector2, seed_id: int, size := 1.):
	var line := PackedVector2Array()
	for i in 150:
		var t := i/149.
		var a := t*TAU
		line.append(at+Vector2(t*150.*size+10.*sin(a*(4.+seed_id%3)+seed_id*2.3),
			(-12.*sin(a*(4.2+.55*seed_id)+seed_id)-8.*cos(a*(1.1+.4*seed_id)+1.))*(1.12-t)*size))
	game.ui.draw_polyline(line,Color("2b3350"),2.4,true)

func half(game, right: bool, shift: Vector2):
	var origin := Vector2(930,400)+shift
	var edge := PackedVector2Array()
	for i in 15:
		edge.append(Vector2(38.+17.*sin(i*2.1)+9.*sin(i*5.3),-330.+i*47.))
	var shape := PackedVector2Array()
	if right:
		shape.append_array(edge)
		shape.append_array(PackedVector2Array([Vector2(350,328),Vector2(346,-330)]))
	else:
		shape.append_array(PackedVector2Array([Vector2(-350,-328)]))
		shape.append_array(edge)
		shape.append(Vector2(-346,330))
	game.ui.draw_set_transform(origin+Vector2(8,12))
	game.ui.draw_colored_polygon(shape,Color(0,0,0,.45))
	game.ui.draw_set_transform(origin)
	game.ui.draw_colored_polygon(shape,PAPER)
	game.ui.draw_polyline(edge,Color("e3dfd3"),2.5,true)
	if right:
		game.ui.draw_string(game.prompt.face,Vector2(120,-160),"Гарын үсэг",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("5b564d"))
		for i in 6: scribble(game,Vector2(126,-98+i*62),i+1,1.12 if i == 5 else .9)
	else:
		game.ui.draw_string(game.prompt.face,Vector2(-310,-276),"ICARUS",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("5b564d"))
		game.ui.draw_string(game.prompt.face,Vector2(-310,-228),"ЗӨВШӨӨРӨЛ · №17",HORIZONTAL_ALIGNMENT_LEFT,-1,27,INK)
		game.ui.draw_string(game.prompt.face,Vector2(-310,-190),"Туршилтад оруулахыг зөвшөөрсөн",HORIZONTAL_ALIGNMENT_LEFT,-1,19,INK)
		for i in 6:
			var y := -94.+i*62.
			game.ui.draw_string(game.prompt.face,Vector2(-310,y),"%d.  %s"%[i+1,NAMES[i]],HORIZONTAL_ALIGNMENT_LEFT,-1,24,INK)
			game.ui.draw_line(Vector2(-310,y+13),Vector2(8,y+13),Color(INK,.28),1.2)
	game.ui.draw_set_transform(Vector2.ZERO)

func paint_form(game):
	game.ui.draw_rect(Rect2(0,0,1860,846),Color("050713dc"))
	half(game,false,Vector2.ZERO)
	half(game,true,gap)
	if gap != Vector2.ZERO: game.caption(806,"← → ↑ ↓   Урагдсан хэсгийг нийлүүлэх          Esc   Хаах",23,game.AMBER)
	elif joined > 5.2: game.caption(806,"Esc   Хаах",23,game.AMBER)
