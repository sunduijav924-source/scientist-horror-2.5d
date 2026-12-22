extends RefCounted
## №2's way back to the hall (Claude, 2026-12-23): switch room, the room №17 lived in, the
## morgue tray made ready for him, the duct, the goods lift. №17 comes home to his own bed.
## Below lives №09, the crawler: blind, it feels steps through the floor from far away and
## finds nobody who is off the floor or standing still.
## Everything about being seen, heard, hidden and chased on this floor is in this file.
const Stand := preload("res://wakeup.gd")
const SEE := 430.
const HEAR := 220.
const HEAR_RUN := 640.
const FEEL := 470.  # the crawler, through the floor
const FEEL_RUN := 1100.
const PUSH_TIME := 1.4
const HOMECOMING := 1500.  # past here in the long room he is heard at the far door
const WARNING := 3.2  # enough to walk to the curtain, not to reach the door and be gone
const TOO_LATE := 300.  # hiding from him closer than this only shows him where
const GRAB := 170.  # the crawler, the same
const HUNT := 335.
const DUCTS := [760.,1240.]  # and one more in the added stretch between them
const CABINET := Vector2(716,590)  # the medicine store, in the long room's own coordinates
const GATE := Rect2(945,150,681,580)
var unlocked := false
var letter_done := false
var tag_done := false
var hiding_at := 0.  # 0 is in the open
var plan: Array = []  # [x, speed, pause]
var step := 0
var rest := 0.
var arriving := -1.
var hunting := false
var lost := 0.
var present := false
var pushing := -1.
var duck := 0.
var gate := -1.
var stay := 0.
var lure_at := -1.  # where a flask broke
var notice := ""
var notice_time := 0.

func reset():
	unlocked = false
	letter_done = false
	tag_done = false
	leave()

func leave():
	hiding_at = 0.
	plan = []
	step = 0
	rest = 0.
	arriving = -1.
	hunting = false
	lost = 0.
	present = false
	pushing = -1.
	duck = 0.
	gate = -1.
	stay = 0.
	lure_at = -1.
	notice_time = 0.

func has(game, phase: int) -> bool:
	return phase in [game.HOLDING,game.MORGUE,game.VENT,game.LIFT]

func enter(game, phase: int):
	leave()
	game.encounter.place(-900.)
	if phase == game.LIFT: arriving = 2.2

func tell(text: String, seconds := 4.):
	notice = text
	notice_time = seconds

func lure(game, at: float):
	## A thrown flask sends either of them to the place it broke, and holds him there a while.
	if not present or game.phase not in [game.HOLDING,game.MORGUE]: return
	if hunting and absf(game.x-game.encounter.center) < GRAB: return
	hunting = false
	lost = 0.
	rest = 0.
	lure_at = clampf(at,125.,game.layout.width-125.)

func arrive(game):
	if present or arriving >= 0.: return
	arriving = WARNING if game.phase == game.HOLDING else .5
	tell("Хаалганы цаана хэн нэгэн байна. Нуугд!" if game.phase == game.HOLDING else "Хэн нэгэн ирж байна. Нуугд!",3.6)

func beams(game) -> Array:
	return [game.to(DUCTS[0]),1250.,game.to(DUCTS[1])]

func spots(game) -> Array:
	match game.phase:
		game.HOLDING: return [game.to(1330.)]
		game.MORGUE: return [game.to(790.),game.to(1450.)]
	return []

func in_tray(game) -> bool:
	return game.phase == game.MORGUE and hiding_at > 0. and hiding_at < game.to(1000.)

func spot_near(game) -> float:
	for at in spots(game):
		if absf(game.x-at) <= 120.: return at
	return 0.

func input(game, key: Key) -> bool:
	if game.character != 2: return false
	var use := key in [KEY_E,KEY_SPACE]
	if game.phase == game.POWER:
		if use and game.at_end(): game.set_room(game.HOLDING,150)
		elif use and game.x <= game.to(346.):
			game.set_room(game.WORKSHOP,1640)
			game.facing = -1
		return true
	if not has(game,game.phase): return false
	if pushing >= 0. or gate >= 0.: return true
	if key == KEY_S:
		if game.phase == game.VENT:
			duck = .8
		elif hiding_at > 0.:
			hiding_at = 0.
			game.hiding = false
		elif spot_near(game) > 0.:
			hiding_at = spot_near(game)
			game.x = hiding_at
			game.hiding = true
			game.walking = false
			game.frame = 0
		return true
	if not use or hiding_at > 0.: return true
	match game.phase:
		game.HOLDING:
			if game.x >= game.to(1540.):
				if arriving < 0.: pushing = 0.
			elif game.x >= game.to(330.) and game.x <= game.to(760.):
				game.papers.read("letter")
		game.MORGUE:
			if game.at_end(): game.set_room(game.VENT,150)
			elif absf(game.x-game.to(790.)) <= 130.: game.papers.read("tag")
			elif absf(game.x-CABINET.x) <= 110.: game.papers.read("stock")
		game.LIFT:
			if game.x >= game.to(1010.) and game.x <= game.to(1580.):
				gate = 0.
				game.walking = false
				game.frame = 0
	return true

func hidden(game) -> bool:
	return hiding_at > 0.

func limit(game, from: float, to: float) -> float:
	## Fallen ducts in the way: duck in time and keep running, or stop at each.
	if game.phase != game.VENT: return to
	for at in beams(game):
		if from <= at-34. and to > at-34. and duck <= 0.: return at-34.
	return to

func advance(game, delta: float):
	notice_time = maxf(0.,notice_time-delta)
	duck = maxf(0.,duck-delta)
	if not has(game,game.phase): return
	var m = game.encounter
	if game.phase == game.HOLDING and not letter_done and game.x > HOMECOMING:
		letter_done = true
		arrive(game)
	if game.phase == game.MORGUE and not tag_done and (game.papers.seen.has("tag") or game.x > game.to(940.)):
		tag_done = true
		arrive(game)
	if game.phase == game.VENT and not present and game.x > game.to(420.): come(game,-60.)
	if arriving >= 0.:
		arriving -= delta
		# Both come in by the way out, so neither room can simply be crossed.
		if game.phase == game.HOLDING: m.door_open = smoothstep(.7,0.,arriving)
		if arriving < 0.: come(game,{game.MORGUE: game.layout.width+160., game.HOLDING: game.to(1650.)}.get(game.phase,-140.))
	m.in_front(game.phase == game.HOLDING and hiding_at > 0.)
	if pushing >= 0.: push(game,delta)
	if gate >= 0. and close_gate(game,delta): return
	if m.door_open > 0. and present and m.center < game.to(1400.): m.door_open = maxf(0.,m.door_open-delta*1.5)
	if not present:
		m.idle(delta)
		return
	sense(game,delta)
	move(game,delta)
	var gap: float = absf(game.x-m.center)
	if gate >= 1.4: return
	if not hidden(game) and gap < 75.: game.catch_player()

func come(game, at: float):
	present = true
	arriving = -1.
	game.encounter.place(at)
	step = 0
	rest = 0.
	match game.phase:
		# He goes to his own bed first, and stands there.
		game.HOLDING:
			plan = [[game.to(560.),165.,3.]]
			tell("Тэр гарах хаалгаар орж ирлээ. Өнгөртөл нь нуугд!",4.)
		game.MORGUE:
			plan = [[game.to(1380.),260.,1.4],[game.to(850.),190.,2.4],[-320.,300.,0.]]
			tell("Гарах замаас ирж байна. Тэр алхааг шалаар мэдэрдэг. Шалнаас дээш гар!",5.)
		_:
			plan = []
			hunting = true

func push(game, delta: float):
	game.walking = false
	pushing += delta
	if pushing >= PUSH_TIME:
		pushing = -1.
		game.set_room(game.MORGUE,150)

func close_gate(game, delta: float) -> bool:
	gate += delta
	if gate >= 1.4 and stay == 0.:
		stay = .01
		game.subtitle.say("Уучлаарай.",3.4)
	if stay > 0.: stay += delta
	if stay >= 5.4:
		game.begin_first()
		return true
	return false

func sense(game, delta: float):
	var m = game.encounter
	var gap: float = game.x-m.center
	if hunting:
		if hidden(game):
			# Hiding works only when he did not see it happen.
			if absf(gap) < (GRAB if m.crawler else TOO_LATE) and lost == 0.:
				hiding_at = 0.
				game.hiding = false
				tell("Оройтлоо. Тэр шалыг мэдэрчихлээ!" if m.crawler else "Нуугдахыг тань харчихлаа!",2.)
				return
			lost += delta
			if lost > 1.6:
				hunting = false
				lost = 0.
				rest = 1.4
		elif m.crawler and game.phase == game.MORGUE and not game.walking and absf(gap) > 90.:
			# A still man leaves no trace in the floor.
			lost += delta
			if lost > .9:
				hunting = false
				lost = 0.
				rest = 1.
		else: lost = 0.
		return
	if hidden(game): return
	var seen: bool = not m.crawler and gap*m.heading > 0. and absf(gap) < SEE
	var reach := HEAR_RUN if game.running else HEAR
	if m.crawler: reach = FEEL_RUN if game.running else FEEL
	var heard: bool = (game.walking and absf(gap) < reach)
	if seen or heard:
		hunting = true
		lure_at = -1.
		lost = 0.
		pushing = -1.

func move(game, delta: float):
	var m = game.encounter
	if m.crawler and hunting and lost > 0.:
		m.glide(m.center,0.,delta)
		return
	if hunting:
		var goal: float = game.x
		if gate >= 1.4: goal = minf(goal-130.,game.to(850.))
		if hidden(game): goal = m.center
		m.glide(goal,HUNT if game.phase in [game.VENT,game.LIFT] else 420.,delta)
		return
	if lure_at >= 0. and rest <= 0.:
		m.glide(lure_at,330.,delta)
		if absf(m.center-lure_at) < 1.:
			lure_at = -1.
			rest = 3.5
		return
	if rest > 0.:
		rest -= delta
		m.glide(m.center,0.,delta)
		return
	if step >= plan.size(): return
	var now: Array = plan[step]
	m.glide(now[0],now[1],delta)
	if absf(m.center-now[0]) < 1.:
		rest = now[2]
		step += 1
		if step >= plan.size():
			if game.phase == game.HOLDING:
				plan = [[game.to(1600.),170.,1.2],[game.to(560.),170.,2.4]]
				step = 0
			else:
				present = false
				tell("Тэр явлаа.",2.5)

func prompts(game, at: Vector2):
	if game.phase == game.POWER:
		if game.at_end(): game.prompt.show_at(at,"Цаашаа")
		elif game.x <= game.to(346.): game.prompt.show_at(at,"Буцах")
		if not game.run_saved: game.caption(65,"Цааш аюултай. Багажийн өрөөний компьютерт явцаа хадгал",25,game.PALE)
		return
	if notice_time > 0.: game.caption(65,notice,26,game.PALE)
	if hiding_at > 0.:
		game.prompt.show_at(at,"Гарч ирэх","S")
		if game.glass.state == game.Glass.HELD: game.throw_prompt.show_at(at-Vector2(0,52),"Зүүн тийш шидэх","G")
		elif game.bag_flasks > 0 and game.flask_ready(): game.throw_prompt.show_at(at-Vector2(0,52),"Колбо гаргах","G")
		return
	if pushing >= 0. or gate >= 0.: return
	var second := false
	match game.phase:
		game.HOLDING:
			if game.x >= game.to(1540.):
				if arriving < 0.: game.prompt.show_at(at,"Хаалга түлхэх")
			elif game.x >= game.to(330.) and game.x <= game.to(760.): game.show_item_hint(game.layout.spot(Vector2(545,560)),"Захиа унших")
		game.MORGUE:
			if game.at_end(): game.prompt.show_at(at,"Цаашаа")
			elif absf(game.x-game.to(790.)) <= 130.:
				game.show_item_hint(game.layout.spot(Vector2(836,515)),"Шошго унших")
				second = true
			elif absf(game.x-CABINET.x) <= 110.: game.show_item_hint(CABINET,"Бүртгэл унших")
		game.VENT:
			for beam in beams(game):
				if game.x > beam-330. and game.x < beam-20.: game.prompt.show_at(at,"Тонгойх","S")
			if game.x < game.to(400.): game.caption(65,"Shift   Гүйх",26,game.AMBER)
		game.LIFT:
			if game.x >= game.to(1010.) and game.x <= game.to(1580.): game.prompt.show_at(at,"Хаалга хаах")
	if spot_near(game) > 0.:
		second = second or game.prompt.visible
		(game.throw_prompt if second else game.prompt).show_at(at-Vector2(0,52 if second else 0),"Нуугдах","S")
	if game.phase in [game.HOLDING,game.MORGUE] and not game.throw_prompt.visible:
		var above := at-Vector2(0,52 if game.prompt.visible else 0)
		if game.glass.state == game.Glass.HELD: game.throw_prompt.show_at(above,"Шидэх","G")
		elif present and game.bag_flasks > 0 and game.flask_ready(): game.throw_prompt.show_at(above,"Колбо гаргах","G")

func pose(game) -> Array:
	## Sheet, crop, scale, lift from the floor, tint, or empty for the ordinary figure.
	if hiding_at > 0.:
		if in_tray(game): return [Stand.SHEET,Stand.POSES[3][1],.36,-44.,Color("3d4359")]
		if game.phase == game.MORGUE: return [Stand.SHEET,Stand.POSES[3][1],.42,-134.,Color("8996b4")]
		return [Stand.SHEET,Stand.POSES[3][1],.5,0.,Color("39405a")]
	if game.phase == game.VENT and duck > 0. and near_beam(game): return [Stand.SHEET,Stand.POSES[3][1],.52,0.,Color("a3b0cc")]
	if gate >= .5: return [game.TRAVELLER,game.STEPS[0],315./453.,-6.,Color("7c5f66")]
	return []

func near_beam(game) -> bool:
	for at in beams(game):
		if absf(game.x-at) < 150.: return true
	return false

func paint_over(game):
	## What stands in front of him.
	if game.phase == game.HOLDING and hiding_at > 0.:
		var cloth: Rect2 = game.layout.area(Rect2(1160,215,342,585))
		game.draw_texture_rect_region(game.layout.PICTURES.holding,cloth,cloth)
	if in_tray(game) and present:
		game.encounter.paint_crawler(game,game.encounter.position.y)
	if game.phase == game.VENT:
		for at in beams(game):
			game.draw_colored_polygon(PackedVector2Array([Vector2(at-64,470),Vector2(at+70,430),Vector2(at+84,486),Vector2(at-50,530)]),Color("28324a"))
			game.draw_colored_polygon(PackedVector2Array([Vector2(at-58,500),Vector2(at+78,460),Vector2(at+84,486),Vector2(at-50,530)]),Color("0d1019"))
			game.draw_polyline(PackedVector2Array([Vector2(at-64,470),Vector2(at+70,430)]),Color("6f82ac"),4.,true)
			game.draw_line(Vector2(at+30,440),Vector2(at+38,104),Color("141a29"),14.)
			game.draw_line(Vector2(at-40,520),Vector2(at-52,560),Color("10131d"),7.)
	if game.phase == game.LIFT and gate >= 0.:
		var shut := smoothstep(0.,1.4,gate)
		var frame: Rect2 = game.layout.area(GATE)
		var step_x := (frame.size.x-32.)/12.
		for i in 13:
			var bar := frame.position.x+16.+i*step_x*shut
			game.draw_line(Vector2(bar,frame.position.y+14.),Vector2(bar,frame.end.y),Color("2c2026"),6.)
			if i > 0:
				for k in 4: game.draw_line(Vector2(bar-step_x*shut,frame.position.y+28.+k*98.),Vector2(bar,frame.position.y+105.+k*98.),Color("241a20"),3.)
	if stay > 2.6:
		game.draw_rect(game.layout.view(),Color(0,0,0,smoothstep(2.6,5.,stay)))
	if pushing >= 0.:
		var c: Vector2 = game.layout.spot(Vector2(1660,430))
		game.draw_arc(c,24.,-PI*.5,-PI*.5+TAU*pushing/PUSH_TIME,32,game.AMBER,4.,true)
