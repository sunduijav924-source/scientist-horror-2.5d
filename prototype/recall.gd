extends Node2D
## What the two men get back (Claude, 2026-12-23). The user's rule: №2 remembers through the
## phone he has to switch on, №1 through the reports and official papers lying in the rooms.
## A page read for the first time opens one torn strip of memory. N lists them, and any page
## can be read again from there. The words are a trial. Nothing here ties the two men together,
## and №2's memories of the war stay without a picture, as decided.
const STAFF := preload("res://camera/colleagues.png")
const CUTS := [0,315,606,903,1187,1536]
const HALL := preload("res://hall.png")
const LENGTH := 4.8
const BAND := Rect2(250,170,1360,400)
const MACHINE := Rect2(620,150,1190,350)
## id: [source, room, line, picture, part of it, staff as [who, foot]]
var facts := {}
var known := {1: {}, 2: {}}
var scene := ""
var time := 0.
var listing := false
var selected := 0
var quick := false  # tests skip the strips
var game: Node2D

func _ready():
	game = get_parent()
	hide()
	var g := game
	var room := func(name: String) -> Texture2D: return load("res://rooms/long/%s.webp" % name)
	facts = {
		1: {
			"order": ["Тушаал", g.EXIT, "Би энд ажилладаг байсан. Бид зургуулаа.", HALL, Rect2(330,420,1190,350), [[0,560],[1,745],[4,985],[2,1190],[3,1370]]],
			"report": ["Туршилтын бүртгэл", g.WARD, "Тэр араатан биш. Бид түүнийг ийм болгосон.", room.call("ward"), Rect2(330,300,1020,300), []],
			"act": ["Угсралтын акт", g.WORKSHOP, "Цагирагийн хэсэг бүрийг би цээжээр мэднэ.", room.call("workshop"), Rect2(640,270,1020,300), []],
			"log": ["Асаалтын бүртгэл", g.POWER, "Бид машиныг асаасан. Долоон минут ажилласан.", HALL, MACHINE, []],
			"tea": ["Зурвас", g.REST, "Барсболд надад №17-гийн тухай ярьсан. Би сонсоогүй.", room.call("rest"), Rect2(380,440,1088,320), [[0,700]]],
			"stop": ["Зурвас", g.CANTEEN, "Тэр биднийг зогсоох гэсэн. Бид түүнийг ятгасан.", room.call("canteen"), Rect2(480,440,1088,320), [[2,760],[4,1010]]],
			"card": ["Төрсөн өдрийн хуудас", g.CANTEEN, "Тэр орой бүгд инээж байсан.", room.call("canteen"), Rect2(480,440,1088,320), [[3,640],[0,780],[1,920],[2,1050]]],
			"diary": ["Дэвтэр", g.OFFICE, "Тэр эргэлзэж байсан. Би анзаарсан ч дуугараагүй.", room.call("office"), Rect2(1180,430,1088,320), [[1,2010]]],
			"file17": ["Хувийн хэрэг · №17", g.ARCHIVE, "Нэрийг нь би хассан. Нэргүй хүнийг хэмжихэд амар.", room.call("archive"), Rect2(420,120,1088,320), []],
			"form": ["Зөвшөөрөл · №17", g.CONTROL, "Зургаа дахь гарын үсэг минийх.", null, Rect2(), []],
			"camera": ["Камер 03", g.CONTROL, "Тэр тавыг нь буудсан. Намайг үлдээсэн.", null, Rect2(), []]},
		2: {
			"phone0": ["Утас · 01", g.WORKSHOP, "Би дайн болж буй газраас ирсэн.", null, Rect2(), []],
			"phone1": ["Утас · 02", g.WORKSHOP, "Бүгд энэ машиныг авах гэж дайтсан.", HALL, MACHINE, []],
			"phone2": ["Утас · 03", g.WORKSHOP, "Би машиныг устгах гэж ирсэн. Чулуу нь үлдчихсэн.", HALL, Rect2(1000,430,510,150), []]}}

func reset():
	known = {1: {}, 2: {}}
	stop()

func begin_first():
	known[1] = {}
	stop()

func stop():
	scene = ""
	listing = false
	hide()

func knows(id: String) -> bool:
	return known[game.character].has(id)

func learn(id: String):
	if facts[game.character].has(id): known[game.character][id] = true

func after(id: String):
	## The page has just been put down.
	if knows(id) or not facts[game.character].has(id): return
	learn(id)
	if quick: return
	scene = id
	time = 0.
	show()
	queue_redraw()

func active() -> bool:
	return scene != ""

func advance(delta: float):
	time += delta
	if time >= LENGTH: stop()
	queue_redraw()

func open_list():
	listing = true
	selected = 0
	show()
	queue_redraw()

func key(code: Key):
	if active():
		if code in [KEY_E,KEY_SPACE,KEY_ESCAPE,KEY_ENTER] and time > .5: time = maxf(time,LENGTH-.5)
		return
	var ids: Array = facts[game.character].keys()
	match code:
		KEY_N, KEY_ESCAPE: stop()
		KEY_UP, KEY_W: selected = posmod(selected-1,ids.size())
		KEY_DOWN, KEY_S: selected = posmod(selected+1,ids.size())
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if knows(ids[selected]) and ids[selected] != "camera":
				stop()
				reread(ids[selected])
	queue_redraw()
	game.queue_redraw()

func reread(id: String):
	if id.begins_with("phone"):
		game.phone.open()
		game.phone.selected = int(id.right(1))
	elif id == "report": game.route.reading = true
	elif id == "form":
		game.beats.joined = 6.
		game.beats.open_form()
	else: game.papers.read(id)

func count() -> String:
	return "ОЙ САНАМЖ     %d / %d" % [known[game.character].size(),facts[game.character].size()]

func _draw():
	if listing: paint_list()
	elif active(): paint_scene()

func noise(i: float, k: float) -> float:
	return sin(i*2.13+k)*.5+sin(i*5.71+k*2.7)*.3+sin(i*11.3+k*.6)*.2

func paint_scene():
	var fact: Array = facts[game.character][scene]
	var alpha := smoothstep(0.,.35,time)*(1.-smoothstep(LENGTH-.5,LENGTH,time))
	var back := Color(.012,.014,.026,alpha)
	draw_rect(Rect2(0,0,1860,846),back)
	# The picture comes in like a bad connection, then holds.
	var lit := alpha*(1. if time > 1.1 else .55+.45*signf(sin(time*31.)+.4))
	var flick := Color(1.5,1.28,.98,lit)
	if fact[3]:
		var part: Rect2 = fact[4]
		var k := BAND.size.x/part.size.x
		var drift := Vector2(-10.*time,0)
		draw_set_transform(BAND.position+drift-part.position*k,0,Vector2(k,k))
		draw_texture_rect_region(fact[3],part.grow(18.),part.grow(18.),flick)
		for person in fact[5]:
			var cell := Rect2(CUTS[person[0]],0,CUTS[person[0]+1]-CUTS[person[0]],538)
			var foot := 742.
			draw_texture_rect_region(STAFF,Rect2(person[1]-cell.size.x*.31,foot-512.*.62,cell.size.x*.62,538.*.62),cell,flick)
		draw_set_transform(Vector2.ZERO)
		draw_rect(BAND,Color(.62,.36,.12,.13*alpha))
	else:
		for i in 90:
			var from := Vector2(BAND.position.x+fposmod(i*197.3-time*22.,BAND.size.x),BAND.position.y+fposmod(i*83.7,BAND.size.y-60.))
			var long := 60.+fposmod(i*41.,150.)
			draw_line(from,from+Vector2(-long*.7,long),Color(.75,.62,.46,.03+.05*fposmod(i*.37,1.))*Color(1,1,1,lit),2.+i%5)
	# Everything outside the torn strip stays dark.
	var top := PackedVector2Array([Vector2(1860,0),Vector2(0,0)])
	var low := PackedVector2Array([Vector2(1860,846),Vector2(0,846)])
	for i in 156:
		# Long tears with short fibres on them, not an even row of teeth.
		var rough := 9.*absf(sin(i*1.9))*absf(sin(i*.37))
		top.append(Vector2(i*12.,BAND.position.y+26.+34.*noise(i*.13,1.)+rough-i*.2))
		low.append(Vector2(i*12.,BAND.end.y-26.+34.*noise(i*.11,4.)-rough-i*.2))
	draw_colored_polygon(top,back)
	draw_colored_polygon(low,back)
	for right in [false,true]:
		var side := PackedVector2Array([Vector2(1860 if right else 0,846),Vector2(1860 if right else 0,0)])
		for i in 72:
			var y := i*12.
			side.append(Vector2((BAND.end.x-60. if right else BAND.position.x+60.)+(400.-y)*.35+60.*noise(i*.3,7. if right else 9.),y))
		draw_colored_polygon(side,back)
	var words := smoothstep(.9,1.7,time)*(1.-smoothstep(LENGTH-.5,LENGTH,time))
	game.write_on(self,670,fact[2],34,Color(game.PALE,words))
	game.write_on(self,730,count(),18,Color(game.AMBER,.8*words))

func paint_list():
	var ids: Array = facts[game.character].keys()
	draw_rect(Rect2(0,0,1860,846),Color("050713ec"))
	var y := 400.-ids.size()*27.
	game.write_on(self,y-56,count(),24,game.AMBER)
	if game.character == 2 and not game.charged():
		game.write_on(self,y+190,"Утас асаагүй байна. Санамж тань утсанд бий.",23,Color(game.PALE,.75))
	for i in ids.size():
		var fact: Array = facts[game.character][ids[i]]
		var at := Vector2(420,y+i*54.)
		if i == selected: draw_rect(Rect2(at.x-22,at.y-8,1064,50),Color("a8cce518"))
		if knows(ids[i]):
			draw_string(game.prompt.face,at+Vector2(0,26),fact[2],HORIZONTAL_ALIGNMENT_LEFT,720,23,game.PALE)
			draw_string(game.prompt.face,at+Vector2(740,26),fact[0],HORIZONTAL_ALIGNMENT_RIGHT,280,18,Color("c9b48e"))
		else:
			# A line he cannot make out. The room is named once he has been in it.
			for k in 5+i%3:
				draw_line(at+Vector2(k*78.+noise(k,i)*12.,18.+noise(k+i,2.)*3.),at+Vector2(k*78.+48.+noise(k,i+3.)*16.,18.+noise(k+i,5.)*3.),Color("4b5468"),9.)
			if game.map.been(fact[1]):
				draw_string(game.prompt.face,at+Vector2(740,26),game.map.plan[fact[1]][4].replace("     "," · "),HORIZONTAL_ALIGNMENT_RIGHT,280,18,Color("6d768a"))
	game.write_on(self,800,"↑ ↓   Сонгох          E   Дахин унших          N   Хаах",22,game.AMBER)
