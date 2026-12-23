extends RefCounted
## №1's way to the archive (Claude, 2026-12-23): two lamps on the stairs, the ward without a
## flask, the workshop №2 unlocked, the switch room, and back through the ward in the dark.
## №2's broken glass is still on the floor. It betrays №1, or calls the creature away.
const OPEN_DOOR := preload("res://workshop/open_door.png")
const Stand := preload("res://wakeup_first/stand.png")
const CROUCH := Rect2(36,785,409,345)
const ARCHIVE_CARD := 1  # О. Жаргалцэцэг
const LEVER_X := 940.
const POWER_DOOR := 236.
const NEAR_GLASS := 140.  # left of the desk, where №2's useful throw always ends
const ACT := Vector2(1310,430)   # the drawing by the hoist, in the pixels of the long room
const LOG := Vector2(1236,606)   # the plate on the first capacitor
const GLASS_REACH := 26.
const LAMPS := Vector2(1010,452)
const LINES := ["ТУРШИЛТЫН ДАРААХ БҮРТГЭЛ · №17", "",
	"Нэрээр нь дуудахад хариу өгөхгүй. Охиных нь",
	"зургийг буцааж өгөв. Урж хаяв.", "",
	"Чимээ гарсан зүг рүү шууд дайрна. Гэрэл",
	"унтарсан үед хөдөлгөөнгүй хүнийг анзаардаггүй.", "",
	"Камерын бичлэгийг дээд давхрын архивт",
	"шилжүүлэв. Зөвхөн менежерийн картаар орно.", "",
	"                                   О. Жаргалцэцэг"]
var power := false
var report_read := false
var reading := false
var glass: Array[float] = []
var crunch := 0.
var refused := 0.  # keeps the lamps' explanation on screen
var tried := false

func reset():
	power = false
	report_read = false
	reading = false
	glass.clear()
	crunch = 0.
	refused = 0.
	tried = false

func begin():
	power = false
	report_read = false
	reading = false
	tried = false
	crunch = 0.
	refused = 0.
	for at in glass:
		if at <= 200.: return
	glass.append(NEAR_GLASS)

func broke(at: float):
	glass.append(clampf(at,NEAR_GLASS,2100.))

func has_card(game) -> bool:
	return game.badge.collected.has(ARCHIVE_CARD)

func dark(game) -> bool:
	return game.character == 1 and power

func near_archive(game) -> bool:
	return game.x >= game.to(game.ending.CLIMB.x-60.) and game.x <= game.to(game.ending.CLIMB.y)

func advance(game, delta: float, from: float):
	crunch = maxf(0., crunch-delta)
	refused = maxf(0., refused-delta)
	if game.phase != game.WARD or not game.walking or crunch > 0.: return
	for at in glass:
		if absf(game.x-at) < GLASS_REACH or (from-at)*(game.x-at) < 0.:
			crunch = 1.1
			game.encounter.hear(Vector2(at,0))
			return

func input(game, key: Key) -> bool:
	## Returns false when the ordinary room controls should handle the key.
	if game.character != 1: return false
	var use := key in [KEY_E,KEY_SPACE]
	match game.phase:
		game.STAIRS:
			if not use: return false
			if game.x >= game.to(1590):
				game.set_room(game.WARD,245)
			elif near_archive(game) and not game.ending.taken:
				tried = true
				if power and has_card(game): game.set_room(game.REST,170)
				else: refused = 5.
			else: return false
			return true
		game.WARD:
			if key == KEY_S and game.x <= game.to(360): return false
			if not use or game.hiding: return true
			if game.x >= game.to(1610): game.set_room(game.WORKSHOP,245)
			elif game.x <= game.to(175):
				game.set_room(game.STAIRS,1680)
				game.facing = -1
			elif game.x <= game.to(380):
				reading = true
				report_read = true
			return true
		game.WORKSHOP:
			if key == KEY_S: return false
			if use and game.x <= game.to(330):
				game.set_room(game.WARD,1560)
				game.facing = -1
			elif use and near_act(game): game.papers.read("act")
			elif use and game.x >= game.to(game.LOCK_X):
				game.set_room(game.POWER,POWER_DOOR+70.)
			return true
		game.POWER:
			if use and absf(game.x-game.to(LEVER_X)) <= 110. and not power:
				game.panel.open()
			elif use and near_log(game): game.papers.read("log")
			elif use and game.x <= game.to(POWER_DOOR+110.):
				game.set_room(game.WORKSHOP,1640)
				game.facing = -1
			return true
	return false

func near_act(game) -> bool:
	return absf(game.x-ACT.x) <= 90.

func near_log(game) -> bool:
	return absf(game.x-LOG.x) <= 90.

func task(game) -> String:
	if not tried: return "Архив дээд давхарт байна. Шатаар өгс"
	if not power: return "Баруун хаалгаар орж, тэжээлийг залга"
	if not has_card(game): return "Архивын хариуцагчийн үнэмлэхийг ол"
	return "Дээд хаалга нээгдэнэ"

func prompts(game, at: Vector2):
	var tab := Input.is_physical_key_pressed(KEY_TAB)
	var fresh: bool = game.encounter.clock < 4.
	match game.phase:
		game.STAIRS:
			if game.x >= game.to(1590): game.prompt.show_at(at,"Ажиглалтын тасаг")
			elif near_archive(game): game.prompt.show_at(at,"Дээд давхар")
			elif absf(game.x-game.to(500)) < 100: game.prompt.show_at(at,"Танхимд буцах")
			if refused > 0.:
				var missing := []
				if not power: missing.append("Тэжээл тасарсан")
				if not has_card(game): missing.append("Архивын үнэмлэх шаардлагатай")
				game.caption(65,"     ·     ".join(missing),25,game.PALE)
			elif fresh or tab: game.caption(65,task(game),25,game.PALE)
		game.WARD:
			if game.hiding: game.prompt.show_at(at,"Гарч ирэх","S")
			elif game.x >= game.to(1610): game.prompt.show_at(at,"Багажийн өрөө")
			elif game.x <= game.to(175): game.prompt.show_at(at,"Шат руу буцах")
			elif game.x <= game.to(380):
				game.prompt.show_at(at,"Тайлан унших")
				if game.x <= game.to(360): game.throw_prompt.show_at(at-Vector2(0,52),"Нуугдах","S")
			if dark(game):
				if fresh or tab: game.caption(65,"Харанхуйд хөдөлгөөнгүй зогсвол анзаарахгүй",25,game.PALE)
			elif fresh or tab: game.caption(65,"Шалан дээрх хагархай шил чимээ гаргана",25,game.PALE)
		game.WORKSHOP:
			game.draw_terminal(at)
			if game.x <= game.to(330): game.prompt.show_at(at,"Ажиглалтын тасаг")
			elif near_act(game): game.show_item_hint(ACT,"Акт унших")
			elif game.x >= game.to(game.LOCK_X): game.prompt.show_at(at,"Цаашаа")
			if fresh or tab: game.caption(65,"Багажийн өрөө     ·     Баруун хаалга онгорхой байна" if not power else "Багажийн өрөө",25,game.PALE)
		game.POWER:
			if absf(game.x-game.to(LEVER_X)) <= 110. and not power: game.prompt.show_at(at,"Самбар нээх")
			elif near_log(game): game.show_item_hint(LOG,"Бүртгэл унших")
			elif game.x <= game.to(POWER_DOOR+110.): game.prompt.show_at(at,"Буцах")
			if refused > 0. and power: game.caption(65,"Дээд давхарт тэжээл очлоо. Тасгийн гэрэл унтарлаа",25,game.PALE)
			elif fresh or tab: game.caption(65,"Цахилгааны өрөө",25,game.PALE)

func shard(game, at: Vector2, seed_id: int, light: Color):
	for j in 9:
		var p := at+Vector2(sin(seed_id*3.1+j*2.7)*30., (j%3)*3.-2.)
		var s := 3.+(j*7+seed_id)%5
		game.draw_colored_polygon(PackedVector2Array([p, p+Vector2(s*1.5,-s*.5), p+Vector2(s*.6,s*.45)]),
			Color("c2d3df")*light if j%3 else Color("6c7f93")*light)

func paint_glass(game):
	var light := Color(.45,.5,.6) if dark(game) else Color(.95,.95,.95)
	for i in glass.size(): shard(game, Vector2(glass[i],game.encounter.GROUND+5.), i+1, light)

func ring(game, at: Vector2, t: float, size: float, color: Color):
	if t <= 0. or t >= 1.: return
	game.draw_set_transform(at,0,Vector2(1,.26))
	game.draw_arc(Vector2.ZERO,12.+size*t,0,TAU,48,Color(color,color.a*(1.-t)),2.,true)
	game.draw_set_transform(Vector2.ZERO)

func paint_noise(game, feet: Vector2):
	# Sound drawn as the flask already draws it, until there is audio.
	if crunch > 0. and game.phase == game.WARD: ring(game, feet, 1.1-crunch, 150., Color(.76,.88,.98,.6))
	if (dark(game) and game.phase == game.WARD) or game.upper.haunted(game):
		var beat := fposmod(game.encounter.cycle/PI,1.)
		if game.encounter.pace > 5.: ring(game, Vector2(game.encounter.center,game.room_floor), beat, 74., Color(.95,.62,.5,.55))

func paint_dark(game):
	## Only outlines remain. The door lamp and the creature's wristband still catch light.
	for i in 3: game.draw_rect(game.layout.view(),Color(.008,.012,.03,.42))
	for i in range(12,0,-1): game.draw_circle(game.layout.spot(Vector2(1617,504)),i*9.,Color(.85,.2,.16,.012))
	game.draw_circle(game.layout.spot(Vector2(1617,504)),4.,Color("d0443a"))
	var creature: Vector2 = Vector2(game.encounter.center,game.encounter.GROUND)
	for i in range(9,0,-1): game.draw_circle(creature+Vector2(0,-150),i*19.,Color(.36,.43,.62,.016))

func paint_lamps(game):
	for i in 2:
		var on: bool = [power and not game.upper.tape,has_card(game)][i]
		var at: Vector2 = game.layout.spot(LAMPS)+Vector2(i*62,0)
		game.draw_rect(Rect2(at-Vector2(22,17),Vector2(44,34)),Color("0a0c13"))
		game.draw_rect(Rect2(at-Vector2(20,15),Vector2(40,30)),Color("20273a"),false,2.)
		var c := Color("5fd08a") if on else Color("d9463c")
		for k in range(7,0,-1): game.draw_circle(at,k*7.,Color(c,.03))
		game.draw_rect(Rect2(at-Vector2(9,6),Vector2(18,12)),c)
		game.draw_string(game.prompt.face,at+Vector2(-30,36),["ТЭЖЭЭЛ","ЭРХ"][i],HORIZONTAL_ALIGNMENT_CENTER,60,12,Color(game.PALE,.62))

func paint_switches(game):
	game.layout.paint(game)
	if power:
		# The load has moved: this panel's own lamp sinks to an ember.
		var lamp: Vector2 = game.layout.spot(Vector2(940,415))
		game.draw_rect(game.layout.view(),Color(.01,.015,.035,.5))
		for k in range(8,0,-1): game.draw_circle(lamp,k*8.,Color(.4,.85,.55,.03))
		game.draw_circle(lamp,6.,Color("5fd08a"))

func paint_report(game):
	game.ui.draw_rect(Rect2(0,0,1860,846),Color("050713d8"))
	game.ui.draw_set_transform(Vector2(930,405),-.017)
	game.ui.draw_rect(Rect2(-346,-338,704,696),Color(0,0,0,.5))
	game.ui.draw_colored_polygon(PackedVector2Array([Vector2(-352,-346),Vector2(346,-350),Vector2(352,318),Vector2(318,350),Vector2(-348,346)]),Color("bdb8ab"))
	game.ui.draw_colored_polygon(PackedVector2Array([Vector2(352,318),Vector2(318,350),Vector2(312,312)]),Color("8f8a7f"))
	for i in 26:
		var y := -330.+i*26.
		game.ui.draw_line(Vector2(-340+fposmod(i*37.,60.),y),Vector2(330-fposmod(i*53.,90.),y+3.),Color(.3,.28,.24,.05),5.)
	game.ui.draw_string(game.prompt.face,Vector2(-300,-290),"ICARUS",HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("5b564d"))
	game.ui.draw_line(Vector2(-300,-275),Vector2(300,-277),Color("5b564d"),2.)
	for i in LINES.size():
		game.ui.draw_string(game.prompt.face,Vector2(-300,-228+i*42),LINES[i],HORIZONTAL_ALIGNMENT_LEFT,620,25 if i == 0 else 23,Color("26242a"))
	game.ui.draw_set_transform(Vector2.ZERO)
	game.caption(805,"Esc   Хаах",23,game.AMBER)
