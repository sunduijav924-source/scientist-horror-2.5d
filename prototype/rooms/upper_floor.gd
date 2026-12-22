extends RefCounted
## The upper floor (Claude, 2026-12-23). No creature comes here. №1 walks through the rooms
## his team lived in, so that Camera 03 shows people he knows. The tape is in a safe whose
## code everybody on the team knew by heart.
const CODE := [0,1,1,8]
var visited := false
var tape := false
var safe := false
var digits := [0,0,0,0]
var slot := 0
var wrong := 0.

func reset():
	visited = false
	tape = false
	safe = false
	digits = [0,0,0,0]
	slot = 0
	wrong = 0.

func has(game, phase: int) -> bool:
	return phase in [game.REST,game.CANTEEN,game.OFFICE]

func enter(_game, _phase: int):
	visited = true

func paint_room(game):
	game.layout.paint(game)
	if game.phase == game.OFFICE:
		# The lamp of the safe under the desk.
		var at: Vector2 = game.layout.spot(Vector2(854,614))
		var color := Color("5fd08a") if tape else Color("d9463c")
		for i in range(5,0,-1): game.draw_circle(at,i*4.,Color(color,.05))
		game.draw_circle(at,3.,color)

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
		game.CANTEEN:
			if game.at_start(): go(game,game.REST,1600,-1)
			elif game.at_end(): game.set_room(game.OFFICE,290)
			elif x <= game.to(690.): game.papers.read("stop")
			elif absf(x-game.to(1147.)) <= 130.: game.papers.read("card")
		game.OFFICE:
			if x <= game.to(400.): go(game,game.CANTEEN,9999,-1)  # by the right door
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
	match game.phase:
		game.REST:
			if x <= game.to(200.): game.prompt.show_at(at,"Шат руу")
			elif x >= game.to(1530.): game.prompt.show_at(at,"Хоолны газар")
			elif absf(x-game.to(1234.)) <= 110.: game.show_item_hint(game.layout.spot(Vector2(1234,350)),"Гэрэл зураг")
			elif x >= game.to(620.) and x <= game.to(1120.): game.show_item_hint(game.layout.spot(Vector2(905,560)),"Тэмдэглэл унших")
		game.CANTEEN:
			if game.at_start(): game.prompt.show_at(at,"Амралтын өрөө")
			elif game.at_end(): game.prompt.show_at(at,"Ажлын өрөө")
			elif x <= game.to(690.): game.show_item_hint(game.layout.spot(Vector2(250,465)),"Зурвас унших")
			elif absf(x-game.to(1147.)) <= 130.: game.show_item_hint(game.layout.spot(Vector2(1147,498)),"Хуудас үзэх")
		game.OFFICE:
			if x <= game.to(400.): game.prompt.show_at(at,"Хоолны газар")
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
				game.subtitle.say("Камер 03.",3.)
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
