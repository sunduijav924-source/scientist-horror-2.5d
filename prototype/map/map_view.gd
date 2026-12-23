extends Node2D
## M opens the old evacuation plan (Claude, 2026-12-23). The plan shows every wall, but a room
## gets its name only once this character has stood in it. The red marks are his own: where to
## go, what is locked, what to fear. They follow from the state of the story, like tasks.gd.
const PAPER := preload("res://map/paper.webp")
const AT := Vector2(150,58)
const SCALE := .088  # every room at the same scale, so the map tells how far it is
const RED := Color("c02a22")
const NAMES := ["ДООД","ДУНД","ДЭЭД"]
## Stroke letters for the hand writing. Each stroke is a row of x,y pairs in a 10 by 14 box.
const HAND := {
	"А": [[0,14,5,0,10,14],[2,9,8,9]], "Б": [[9,0,1,0,1,14,7,14,9,11,7,7,1,7]], "В": [[1,0,1,14,7,14,9,10,6,7,1,7],[1,0,7,0,8,3,6,7]],
	"Г": [[9,0,1,0,1,14]], "Е": [[9,0,1,0,1,14,9,14],[1,7,7,7]], "Ж": [[5,0,5,14],[0,0,5,7,0,14],[10,0,5,7,10,14]],
	"И": [[1,0,1,14,9,0,9,14]], "Й": [[1,0,1,14,9,0,9,14],[3,-4,5,-2,7,-4]], "К": [[1,0,1,14],[9,0,1,7,9,14]], "Л": [[0,14,4,0,9,0,9,14]],
	"М": [[0,14,1,0,5,8,9,0,10,14]], "Н": [[1,0,1,14],[9,0,9,14],[1,7,9,7]], "О": [[5,0,1,3,1,11,5,14,9,11,9,3,5,0]], "Р": [[1,14,1,0,8,1,8,7,1,8]],
	"С": [[9,2,5,0,1,4,1,10,5,14,9,12]], "Т": [[0,0,10,0],[5,0,5,14]], "У": [[0,0,5,8],[10,0,3,14]], "Ү": [[0,0,5,7,10,0],[5,7,5,14]],
	"Х": [[0,0,10,14],[10,0,0,14]], "Ц": [[1,0,1,14,10,14,10,17],[8,0,8,14]], "Ч": [[1,0,1,6,8,8],[8,0,8,14]], "Ш": [[0,0,0,14,10,14,10,0],[5,0,5,14]],
	"Ь": [[1,0,1,14,8,13,8,8,1,7]], "Э": [[1,2,5,0,9,4,9,10,5,14,1,12],[4,7,9,7]], "!": [[2,0,2,9],[2,13,2,14]], "?": [[0,3,4,0,8,3,4,8,4,10],[4,13,4,14]]}
var game: Node2D
var plan := {}      # phase: [floor, x, y, height, name, dividers]
var ways := {}      # floor: lines of corridor
var visited := {1: {}, 2: {}}
var level := 1

func _ready():
	game = get_parent()
	hide()
	plan = {
		game.ESCAPE: [2,58,110,104,"Ослын гарц",[],160], game.REST: [2,384,212,96,"Амралтын өрөө",[.42],260],
		game.CANTEEN: [2,642,330,120,"Хоолны газар",[.17],400], game.OFFICE: [2,930,110,96,"Ажлын өрөө",[],158],
		game.ARCHIVE: [2,930,262,96,"Архив",[],310],
		game.CHRONO: [2,930,410,96,"Цагийн өрөө",[],458], game.CHAMBER: [0,884,300,116,"Туршилтын камер",[],358],
		game.ECHO: [2,58,280,96,"Цуурайн өрөө",[],328],
		game.CONTROL: [2,1206,356,112,"Хяналтын өрөө",[],420],
		game.EXIT: [1,110,150,150,"Танхим",[],250], game.STAIRS: [1,392,380,74,"Шат",[],424],
		game.WARD: [1,672,316,136,"Ажиглалтын тасаг",[],420], game.WORKSHOP: [1,985,506,108,"Багажийн өрөө",[],566],
		game.POWER: [0,58,170,116,"Цахилгааны өрөө",[.5],240], game.HOLDING: [0,340,330,96,"Байрлуулах өрөө",[.72],384],
		game.MORGUE: [0,604,306,124,"Агуулах     Морг",[.4],384], game.VENT: [0,884,500,76,"Агааржуулалт",[],546],
		game.LIFT: [0,1158,258,116,"Ачааны лифт",[.5],330], game.CRYO: [0,1158,500,96,"Хүйтэн хийн өрөө",[],548]}
	ways = {
		2: [[170,280,170,214],[296,328,332,328],[332,260,332,350],[332,260,384,260],[600,260,622,260,622,400,642,400],[879,400,904,400,904,458,930,458],[1045,410,1045,358],[1045,262,1045,206],[1162,158,1184,158,1184,420,1206,420]],
		1: [[274,250,330,250,330,424,392,424],[617,420,672,420],[895,420,938,420,938,566,985,566],[500,380,500,290],[1205,566,1262,566]],
		0: [[120,170,120,112],[295,240,318,240,318,384,340,384],[565,384,604,384],[849,384,866,384,866,358,884,358],[1003,416,1003,500],[1118,546,1158,546],[1262,500,1262,374]]}

func reset(): visited = {1: {}, 2: {}}

func width(phase: int) -> float:
	var names := {game.EXIT: "", game.STAIRS: "stairs", game.WARD: "ward", game.WORKSHOP: "workshop", game.CONTROL: "control",
		game.POWER: "power", game.HOLDING: "holding", game.MORGUE: "morgue", game.VENT: "vent", game.LIFT: "lift",
		game.REST: "rest", game.CANTEEN: "canteen", game.OFFICE: "office", game.ESCAPE: "escape",
		game.CHRONO: "chrono", game.CHAMBER: "chamber", game.ECHO: "echo",
		game.ARCHIVE: "archive", game.CRYO: "cryo"}
	return (game.layout.DATA.data[names[phase]].width if names[phase] != "" else game.layout.SCREEN)*SCALE

func enter(phase: int):
	if plan.has(phase): visited[game.character][phase] = true

func open():
	if not plan.has(game.phase): return
	enter(game.phase)
	level = plan[game.phase][0]
	show()
	queue_redraw()

func key(code: Key):
	match code:
		KEY_M, KEY_ESCAPE, KEY_E: hide()
		KEY_UP, KEY_W: level = mini(2,level+1)
		KEY_DOWN, KEY_S: level = maxi(0,level-1)
	queue_redraw()
	game.queue_redraw()

func been(phase: int) -> bool:
	return visited[game.character].has(phase)

func target() -> Array:
	## [room, place along it 0..1, word]. Only what he has reason to know.
	var g := game
	if g.character == 2:
		if g.door.state != g.door.OPEN: return [g.EXIT,.86,"КАРТ"]
		if g.lower.unlocked: return [g.EXIT,.62,"БУЦАХ"]
		if not g.charged(): return [g.WORKSHOP,.6,"ЦЭНЭГ"] if been(g.WORKSHOP) else [g.WARD,.94,"?"]
		return [g.WORKSHOP,.92,"ТҮЛХЭХ" if g.phone.done() else "УТАС"]
	if g.ending.taken: return [g.ESCAPE,.77,"ГАРЦ"]
	if g.duel.finished(): return [g.EXIT,.67,"ЧУЛУУ"]
	if g.gun_state != g.Gun.HIDDEN: return [g.EXIT,.5,"БУУ"]
	if g.upper.tape and not g.deck.cued and g.phase == g.CONTROL: return [g.CONTROL,.36,"02:??"]
	if g.upper.tape: return [g.CONTROL,.36,"КАМЕР"]
	if g.upper.visited and been(g.CHRONO) and not g.chrono.solved: return [g.CHRONO,.55,"ЦАГ"]
	if g.upper.visited and been(g.ARCHIVE) and not g.archive.solved: return [g.ARCHIVE,.7,"БАЙР"]
	if g.upper.visited: return [g.OFFICE,.54,"ХАЛЬС"] if been(g.OFFICE) else [g.CONTROL,.36,"КАМЕР"]
	if g.phase == g.EXIT and not g.route.tried and not g.route.power and not g.recall.knows("order"): return [g.EXIT,.14,"БИЧИГ"]
	if not g.route.tried and not g.route.power: return [g.STAIRS,.8,"АРХИВ"]
	if not g.route.power: return [g.POWER,.3,"ТЭЖЭЭЛ"]
	if not g.route.has_card(g): return [g.EXIT,.5,"КАРТ"]
	return [g.STAIRS,.8,"АРХИВ"]

func crosses() -> Array:
	## Doors that will not open yet: [floor, x, y].
	var g := game
	var out := []
	if g.door.state != g.door.OPEN: out.append([1,302,250])
	if g.character == 2:
		if been(g.STAIRS): out.append([1,500,338])
		if been(g.WORKSHOP) and not g.lower.unlocked: out.append([1,1234,566])
	elif g.route.tried and not (g.route.power and g.route.has_card(g)): out.append([1,500,338])
	return out

func _draw():
	draw_rect(Rect2(0,0,1860,846),Color(.012,.016,.03,.80))
	draw_set_transform(AT+Vector2(6,14),-.006)
	draw_texture(PAPER,Vector2.ZERO,Color(0,0,0,.55))
	draw_set_transform(AT,-.006)
	draw_texture(PAPER,Vector2.ZERO,Color(1.06,1.05,1.02))
	paint_other_floors()
	for way in ways[level]:
		var line := PackedVector2Array()
		for i in range(0,way.size(),2): line.append(Vector2(way[i],way[i+1]))
		draw_polyline(line,Color("b5b2a8"),22.)
	for phase in plan:
		if plan[phase][0] == level: paint_room(phase)
	paint_signs()
	for at in crosses():
		if at[0] == level: cross(Vector2(at[1],at[2]))
	paint_target()
	paint_player()
	draw_set_transform(Vector2.ZERO)
	paint_levels()
	game.write_on(self,818,"↑ ↓   Давхар солих          M   Хаах",22,game.AMBER)

func paint_other_floors():
	# The sheet below shows through: the same building, one floor away.
	for phase in plan:
		if plan[phase][0] == posmod(level-1,3): draw_rect(Rect2(box(phase).position+Vector2(34,96),box(phase).size),Color("45454a",.20),false,3.)

func box(phase: int) -> Rect2:
	var room: Array = plan[phase]
	return Rect2(room[1],room[2],width(phase),room[3])

func paint_room(phase: int):
	var room := box(phase)
	var known := been(phase)
	if not known:
		draw_rect(room,Color("4b4a48",.34))
		var step := 13.
		for i in int(room.size.x/step):
			if i%2: continue
			draw_line(room.position+Vector2(i*step,0),room.position+Vector2((i+1)*step,0),Color("2f2e2f",.6),1.5)
			draw_line(Vector2(room.position.x+i*step,room.end.y),Vector2(room.position.x+(i+1)*step,room.end.y),Color("2f2e2f",.6),1.5)
		draw_string(game.prompt.face,room.position+Vector2(0,room.size.y*.5+8),"—",HORIZONTAL_ALIGNMENT_CENTER,room.size.x,20,Color("2f2e2f",.6))
		return
	draw_rect(Rect2(room.position+Vector2(4,5),room.size),Color(0,0,0,.25))
	draw_rect(room,Color("3a332e") if phase != game.phase else Color("51443a"))
	draw_rect(room,Color("1d1a1a"),false,4.)
	for part in plan[phase][5]:
		var x: float = room.position.x+room.size.x*part
		draw_line(Vector2(x,room.position.y),Vector2(x,room.end.y-26.),Color("1d1a1a"),3.)
	var names: PackedStringArray = plan[phase][4].split("     ")
	var left := 0.
	for i in names.size():
		var right: float = 1. if names.size() == 1 or i == 1 else plan[phase][5][0]
		draw_string(game.prompt.face,room.position+Vector2(left*room.size.x+4,24),names[i],HORIZONTAL_ALIGNMENT_CENTER,(right-left)*room.size.x-8,16,Color("d6cfc0"))
		left = right

func paint_signs():
	# Stairs, and the places where he can save.
	var steps: Array = {2: [Vector2(332,350)], 1: [Vector2(500,290),Vector2(1262,566)], 0: [Vector2(120,112)]}[level]
	for at in steps:
		draw_rect(Rect2(at-Vector2(15,15),Vector2(30,30)),Color("26282c"))
		draw_polyline(PackedVector2Array([at+Vector2(-10,9),at+Vector2(-5,9),at+Vector2(-5,4),at+Vector2(0,4),at+Vector2(0,-1),at+Vector2(5,-1),at+Vector2(5,-6),at+Vector2(11,-6)]),Color("c4c1b6"),3.)
	for place in [[game.EXIT,.1],[game.WORKSHOP,.36],[game.OFFICE,.6],[game.CRYO,.8]]:
		if plan[place[0]][0] != level or not been(place[0]): continue
		var room := box(place[0])
		var at := Vector2(room.position.x+room.size.x*place[1]+4,room.end.y-20.)
		draw_rect(Rect2(at-Vector2(11,11),Vector2(22,22)),Color("3b62b8"))
		draw_rect(Rect2(at-Vector2(6.5,6),Vector2(13,9)),Color("e4e8f0"),false,2.)
		draw_line(at+Vector2(-4,7),at+Vector2(4,7),Color("e4e8f0"),2.)

func paint_player():
	if plan[game.phase][0] != level: return
	var room := box(game.phase)
	var at := Vector2(room.position.x+room.size.x*clampf(game.x/game.layout.width,.03,.97),plan[game.phase][6])
	var f := Vector2(game.facing,1)
	var arrow := PackedVector2Array([Vector2(21,0)*f,Vector2(-19,-14)*f,Vector2(-10,0)*f,Vector2(-19,14)*f])
	var shade := PackedVector2Array()
	for i in 4:
		arrow[i] += at
		shade.append(arrow[i]+Vector2(2,3))
	draw_colored_polygon(shade,Color(0,0,0,.5))
	draw_colored_polygon(arrow,Color("f0c14b"))
	arrow.append(arrow[0])
	draw_polyline(arrow,Color("2a2015"),2.,true)

func pencil(points: PackedVector2Array, id: int, wide := 4.):
	## A felt pen: the line shakes, and is gone over a second time in places.
	var line := PackedVector2Array()
	for i in points.size()-1:
		var n := maxi(1,int(points[i].distance_to(points[i+1])/7.))
		for k in n:
			var p := points[i].lerp(points[i+1],float(k)/n)
			line.append(p+Vector2(sin(id*7.3+line.size()*1.7),cos(id*3.1+line.size()*2.3))*.8)
	line.append(points[-1])
	draw_polyline(line,Color(RED,.92),wide,true)
	if line.size() > 4: draw_polyline(line.slice(0,line.size()*2/3),Color("d8574a",.5),wide*.5,true)

func cross(at: Vector2):
	pencil(PackedVector2Array([at+Vector2(-15,-17),at+Vector2(14,16)]),3,5.)
	pencil(PackedVector2Array([at+Vector2(15,-15),at+Vector2(-16,17)]),8,5.)

func write(text: String, at: Vector2, size: float):
	var x := 0.
	for i in text.length():
		for stroke in HAND.get(text[i],[]):
			var points := PackedVector2Array()
			for k in range(0,stroke.size(),2):
				points.append(at+Vector2(x+stroke[k]*size-stroke[k+1]*size*.12,stroke[k+1]*size+sin(i*2.1)*2.))
			pencil(points,i*5+text.length(),3.2)
		x += (13.5 if text[i] not in ["!"] else 6.)*size

func word_width(text: String, size: float) -> float:
	return text.length()*13.5*size

func paint_target():
	var to := target()
	if plan[to[0]][0] != level: return
	var room := box(to[0])
	var at := Vector2(room.position.x+room.size.x*to[1],room.end.y-22.)
	var ring := PackedVector2Array()
	for i in 25: ring.append(at+Vector2(cos(i*.29-1.9)*(25.+i*.12),sin(i*.29-1.9)*(20.+i*.1)))
	pencil(ring,5,4.)
	if to[2] == "?":
		write("?",at-Vector2(6,11),1.5)
		return
	pencil(PackedVector2Array([at+Vector2(1,-11),at+Vector2(0,3)]),2,4.5)
	draw_circle(at+Vector2(0,10),2.8,RED)
	write(to[2],Vector2(clampf(at.x-word_width(to[2],1.45)*.5,50.,1330.),room.end.y+18.),1.45)
	# What he has learned to fear.
	if level == 1 and been(game.WARD) and to[0] != game.WARD: write("ЧИМЭЭ!",box(game.WARD).position+Vector2(62,-32),1.2)
	if level == 0 and been(game.MORGUE): write("АЛХАА!",box(game.MORGUE).position+Vector2(70,-32),1.2)

func paint_levels():
	var goal: int = plan[target()[0]][0]
	for i in 3:
		var at := Vector2(1722,520-i*96.)
		var on := i == level
		draw_colored_polygon(PackedVector2Array([at+Vector2(-46,12),at+Vector2(0,34),at+Vector2(46,12),at+Vector2(0,44)]),Color(0,0,0,.6))
		draw_colored_polygon(PackedVector2Array([at+Vector2(-46,8),at+Vector2(0,-15),at+Vector2(46,8),at+Vector2(0,31)]),Color("f0c14b") if on else Color("6d6f73"))
		draw_string(game.prompt.face,at+Vector2(-60,64),NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,120,17,Color("f0c14b") if on else Color("9a9ca0"))
		if plan[game.phase][0] == i: draw_circle(at+Vector2(0,8),5.,Color("2a2015"))
		if goal == i and not on: draw_circle(at+Vector2(56,-2),7.,Color("c23a30"))
