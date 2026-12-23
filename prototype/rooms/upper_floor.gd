extends RefCounted
## The upper floor (Claude, 2026-12-23). №1 walks through the rooms
## his team lived in, so that Camera 03 shows people he knows. The tape is in a safe whose
## code everybody on the team knew by heart.
## Taking the tape out trips the lights. Once Camera 03 has been seen, №17 is in the canteen on
## the way back. The rule is the one learned in the dark ward: a man who stands still is only
## wall, so he has to be let past (Claude, 2026-12-24).
const CODE := [0,1,1,8]
var visited := false
var tape := false
var safe := false
var digits := [0,0,0,0]
var slot := 0
var wrong := 0.
var since := 99.  # seconds since the lights went
var named := false  # №17 has heard his daughter's name. Once, and never again.
var calm := 0.
var retry := {}   # the canteen as he entered it, for being caught there

func reset():
	visited = false
	tape = false
	safe = false
	digits = [0,0,0,0]
	slot = 0
	wrong = 0.
	since = 99.
	named = false
	calm = 0.
	retry = {}

func has(game, phase: int) -> bool:
	return phase in [game.REST,game.CANTEEN,game.CHRONO,game.ARCHIVE,game.OFFICE]

func dark(game) -> bool:
	return tape and game.character == 1 and has(game,game.phase)

func haunted(game) -> bool:
	return dark(game) and game.phase == game.CANTEEN and game.gun_state != game.Gun.HIDDEN

func enter(game, _phase: int):
	visited = true
	calm = 0.
	if not haunted(game): return
	# From the far end towards the door he came in by. Both ends leave room to get through.
	var m = game.encounter
	var right: bool = game.x > game.layout.width*.5
	m.dark = true
	m.low = 480.
	m.high = game.layout.width-560.
	m.mode = m.PATROL
	m.place(m.low if right else m.high)
	m.target = m.high if right else m.low
	m.heading = 1. if right else -1.
	m.turn = 1. if right else 0.
	m.wait = 0.
	retry = game.SaveGame.snapshot(game)

func can_call(game) -> bool:
	## Barsbold's note gives the name. He promised to remind him.
	return haunted(game) and not named and (game.papers.seen.has("tea") or game.papers.seen.has("file17")) and game.x > 300. \
		and absf(game.encounter.center-game.x) < 640.

func listen(game, delta: float):
	## He stands and listens. For these seconds he may be walked past.
	var m = game.encounter
	calm = maxf(0.,calm-delta)
	m.clock += delta
	m.glide(m.center,0.,delta)
	m.turn = move_toward(m.turn,1. if game.x > m.center else 0.,delta*2.)
	if calm > 0.: return
	# Then it is gone again, and he walks off, away from the voice.
	m.mode = m.PATROL
	m.target = m.low if game.x > m.center else m.high
	m.heading = signf(m.target-m.center)

func paint_dark(game):
	# One flicker, then only the small battery lamp by the way out.
	var out := smoothstep(.35,.45,since)-.7*(smoothstep(.55,.6,since)-smoothstep(.75,.9,since))
	for i in 3: game.draw_rect(game.layout.view(),Color(.008,.012,.03,.27*out))
	var lamp := Vector2(92,330)
	game.draw_rect(Rect2(lamp-Vector2(17,8),Vector2(34,16)),Color("0a0c13"))
	for i in range(12,0,-1): game.draw_circle(lamp,i*11.,Color(.85,.2,.16,.014*out))
	game.draw_circle(lamp,4.,Color("d0443a"))
	if game.encounter.visible:
		var creature := Vector2(game.encounter.center,game.room_floor)
		for i in range(9,0,-1): game.draw_circle(creature+Vector2(0,-150),i*19.,Color(.36,.43,.62,.016))

func paint_room(game):
	# With №17 in the room the picture is drawn behind him, by encounter.gd.
	if not game.encounter.visible: game.layout.paint(game)
	if game.phase == game.CHRONO: game.chrono.paint_room(game)
	if game.phase == game.ARCHIVE: game.archive.paint_room(game)
	if dark(game): paint_dark(game)
	if game.phase == game.OFFICE:
		# The lamp of the safe under the desk.
		var at: Vector2 = game.layout.spot(Vector2(854,614))
		var color := Color("5fd08a") if tape else Color("d9463c")
		for i in range(5,0,-1): game.draw_circle(at,i*4.,Color(color,.05))
		game.draw_circle(at,3.,color)
		# The old computer still runs, so he can save here.
		for k in range(6,0,-1): game.draw_circle(Vector2(1787,518),k*13.,Color(.45,.85,.75,.014))
		game.draw_rect(Rect2(1762,498,46,40),Color(.36,.72,.64,.20))
		for k in 4: game.draw_rect(Rect2(1767,504+k*8,14+k*37%22,2),Color(.62,.95,.84,.55))

func input(game, key: Key) -> bool:
	if game.character != 1: return false
	if key not in [KEY_E,KEY_SPACE]: return has(game,game.phase)
	var x: float = game.x
	match game.phase:
		game.REST:
			if x <= game.to(200.): go(game,game.STAIRS,1150,-1)
			elif x >= game.to(1530.): game.set_room(game.CANTEEN,170)
			elif absf(x-game.to(1234.)) <= 110.: game.subtitle.say("Тавуулаа инээж байна. Энэ зургийг би авсан.",4.2)
			elif x >= game.to(620.) and x <= game.to(1120.): game.papers.read("tea")
		game.CHRONO: game.chrono.input(game)
		game.ARCHIVE: game.archive.input(game)
		game.CANTEEN:
			if can_call(game):
				named = true
				calm = 6.
				game.subtitle.say("Номин. Таны охин Номин.",4.)
			elif game.at_start(): go(game,game.REST,1600,-1)
			elif game.at_end(): game.set_room(game.CHRONO,290)
			elif x <= game.to(690.): game.papers.read("stop")
			elif absf(x-game.to(1147.)) <= 130.: game.papers.read("card")
		game.OFFICE:
			if x <= game.to(400.): go(game,game.ARCHIVE,9999,-1)  # by the right door
			elif game.at_end(): game.set_room(game.CONTROL,game.ControlRoom.DOOR_X)
			elif absf(x-game.to(820.)) <= 105. and not tape: safe = true
			elif absf(x-game.to(1066.)) <= 135.: game.papers.read("diary")
		_: return false
	return true

func go(game, room: int, at: float, face: int):
	game.set_room(room,at)
	game.facing = face

func prompts(game, at: Vector2):
	var x: float = game.x
	if haunted(game) and (game.encounter.clock < 5. or Input.is_physical_key_pressed(KEY_TAB)):
		game.caption(65,"Тэр энд байна. Ойртоход нь хөдөлгөөнгүй зогс",25,game.PALE)
	match game.phase:
		game.REST:
			if x <= game.to(200.): game.prompt.show_at(at,"Шат руу")
			elif x >= game.to(1530.): game.prompt.show_at(at,"Хоолны газар")
			elif absf(x-game.to(1234.)) <= 110.: game.show_item_hint(game.layout.spot(Vector2(1234,350)),"Гэрэл зураг")
			elif x >= game.to(620.) and x <= game.to(1120.): game.show_item_hint(game.layout.spot(Vector2(905,560)),"Тэмдэглэл унших")
		game.CHRONO: game.chrono.prompts(game,at)
		game.ARCHIVE: game.archive.prompts(game,at)
		game.CANTEEN:
			if can_call(game): game.prompt.show_at(at,"Нэрээр нь дуудах")
			elif game.at_start(): game.prompt.show_at(at,"Амралтын өрөө")
			elif game.at_end(): game.prompt.show_at(at,"Цагийн өрөө")
			elif x <= game.to(690.): game.show_item_hint(game.layout.spot(Vector2(250,465)),"Зурвас унших")
			elif absf(x-game.to(1147.)) <= 130.: game.show_item_hint(game.layout.spot(Vector2(1147,498)),"Хуудас үзэх")
		game.OFFICE:
			if x <= game.to(400.): game.prompt.show_at(at,"Архив")
			elif game.at_end(): game.prompt.show_at(at,"Хяналтын өрөө")
			elif absf(x-game.to(820.)) <= 105. and not tape: game.show_item_hint(game.layout.spot(Vector2(820,652)),"Сейф")
			elif absf(x-game.to(1066.)) <= 135.: game.show_item_hint(game.layout.spot(Vector2(1066,512)),"Дэвтэр унших")

func key(game, code: Key):
	match code:
		KEY_ESCAPE: safe = false
		KEY_LEFT, KEY_A: slot = posmod(slot-1,4)
		KEY_RIGHT, KEY_D: slot = posmod(slot+1,4)
		KEY_UP, KEY_W: digits[slot] = posmod(digits[slot]+1,10)
		KEY_DOWN, KEY_S: digits[slot] = posmod(digits[slot]-1,10)
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if digits == CODE:
				tape = true
				safe = false
				since = 0.
				game.subtitle.say("Камер 03. Гэрэл унтарчихлаа.",4.)
			else: wrong = 1.
		_:
			if code >= KEY_0 and code <= KEY_9:
				digits[slot] = code-KEY_0
				slot = mini(3,slot+1)

func paint_safe(game):
	game.ui.draw_rect(Rect2(0,0,1860,846),Color("050713e4"))
	game.ui.draw_rect(Rect2(640,190,580,440),Color("151a27"))
	game.ui.draw_rect(Rect2(648,198,564,424),Color("37435e"),false,5.)
	for at in [Vector2(676,226),Vector2(1184,226),Vector2(676,594),Vector2(1184,594)]: game.ui.draw_circle(at,8.,Color("46536f"))
	game.write_on(game,262,"САР   ·   ӨДӨР",20,Color("8f9bb5"))
	for i in 4:
		var box := Rect2(712+i*112+(18 if i > 1 else 0)-9,310,92,132)
		game.ui.draw_rect(box,Color("0a0c12"))
		game.ui.draw_rect(box,game.AMBER if i == slot else Color("37435e"),false,3.)
		game.ui.draw_string(game.font,box.position+Vector2(0,98),str(digits[i]),HORIZONTAL_ALIGNMENT_CENTER,92,78,game.PALE)
	game.ui.draw_circle(Vector2(930,522),13.,Color("d9463c",.35+.65*wrong) if wrong > 0. else Color("5a3a34"))
	if wrong > 0.: game.write_on(game,582,"Нээгдсэнгүй",21,Color("d98a80"))
	game.caption(716,"← →  Орон сонгох        ↑ ↓  Солих        E  Нээх        Esc  Хаах",23,game.AMBER)
