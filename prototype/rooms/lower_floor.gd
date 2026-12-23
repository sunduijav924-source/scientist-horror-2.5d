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
const GATE_TIME := 1.4
const PUSH_TIME := 1.4
const BED := 510.
const BED_SHEET := preload("res://photo17/bed.png")
const BED_X := preload("res://photo17/bed_x.json")
const BED_FPS := 30.
var approaching_bed := false
var bed_time := -1.
const TOO_LATE := 300.  # hiding from him closer than this only shows him where
const GRAB := 170.  # the crawler, the same
const HUNT := 335.
const DUCTS := [760.,1240.]  # and one more in the added stretch between them
const CABINET := Vector2(716,590)  # the medicine store, in the long room's own coordinates
const GATE := Rect2(945,150,681,580)
var unlocked := false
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
var lure_at := -1.  # where a flask broke
var notice := ""
var notice_time := 0.

func reset():
	unlocked = false
	tag_done = false
	leave()

func leave():
	approaching_bed = false
	bed_time = -1.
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
	lure_at = -1.
	notice_time = 0.

func has(game, phase: int) -> bool:
	return phase in [game.HOLDING,game.MORGUE,game.CHAMBER,game.VENT,game.LIFT]

func enter(game, phase: int):
	leave()
	game.encounter.place(-900.)
	if phase == game.LIFT: arriving = 2.2
	if phase == game.CHAMBER: game.chamber.enter(game)
	# Two long rooms lie behind him by now: caught in the duct, he runs the duct again.
	if phase in [game.VENT,game.LIFT]: game.upper.retry = game.SaveGame.snapshot(game)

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

func after_photo(game):
	if game.phase != game.HOLDING or present: return
	come(game,2005.)
	game.encounter.turn = 0.
	game.encounter.heading = -1.
	game.encounter.door_open = 1.
	rest = 1.5
	tell("Орны доор нуугд!   [S]",4.)
	game.queue_redraw()

func beams(game) -> Array:
	return [game.to(DUCTS[0]),1250.,game.to(DUCTS[1])]

func spots(game) -> Array:
	match game.phase:
		game.HOLDING: return [BED,game.to(1330.)] if present else []
		game.MORGUE: return [game.to(790.),game.to(1450.)]
	return []

func in_tray(game) -> bool:
	return game.phase == game.MORGUE and hiding_at > 0. and hiding_at < game.to(1000.)

func spot_near(game) -> float:
	for at in spots(game):
		if at == BED and game.phase == game.HOLDING and near_bed(game): return at
		if absf(game.x-at) <= 120.: return at
	return 0.

func near_bed(game) -> bool:
	return game.x >= game.to(330.) and game.x <= game.to(760.)

func entering_bed() -> bool:
	return approaching_bed or bed_time >= 0.

func bed_frame() -> int:
	return floori(bed_time*BED_FPS) if bed_time >= 0. else BED_X.data.size()-1

func approach_bed(game, delta:float):
	game.running = false
	game.x = move_toward(game.x,BED_X.data[0],game.SPEED*delta)
	if game.x == BED_X.data[0]:
		approaching_bed = false
		bed_time = 0.

func slide_under(game, delta:float):
	game.walking = false
	game.facing = 1
	bed_time += delta
	if bed_time >= BED_X.data.size()/BED_FPS:
		bed_time = -1.
		hiding_at = BED
		game.hiding = true
	game.x = BED_X.data[bed_frame()]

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
			if game.phase == game.HOLDING and spot_near(game) == BED:
				if not game.glass.throwing():
					notice_time = 0.
					approaching_bed = true
				return true
			hiding_at = spot_near(game)
			game.x = hiding_at
			game.hiding = true
			game.walking = false
			game.frame = 0
		return true
	if not use or hiding_at > 0.: return true
	match game.phase:
		game.CHAMBER: game.chamber.input(game)
		game.HOLDING:
			if game.x >= game.to(1540.):
				if present: pushing = 0.
				else: tell("Орны дэргэдэх зургийг шалга.")
			elif near_bed(game):
				if present: return true
				if game.photo.solved and not game.papers.seen.has("letter"):
					# Read before he died. It is not asked of the player twice.
					game.papers.seen["letter"] = true
				if game.papers.seen.has("letter"):
					game.walking = false
					game.frame = 0
					game.photo.open()
				else: game.papers.read("letter")
		game.MORGUE:
			if game.at_end(): game.set_room(game.CHAMBER,290)
			elif absf(game.x-game.to(790.)) <= 130.: game.papers.read("tag")
			elif absf(game.x-CABINET.x) <= 110.: game.papers.read("stock")
		game.LIFT:
			if game.x >= game.to(1010.) and game.x <= game.to(1580.):
				gate = 0.
				game.subtitle.clear()
				game.walking = false
				game.frame = 0
	return true

func hidden(game) -> bool:
	return hiding_at > 0.

func limit(game, from: float, to: float) -> float:
	## Fallen ducts in the way: duck in time and keep running, or stop at each.
	if game.phase == game.CHAMBER: return from if game.chamber.busy() else game.chamber.limit(from,to)
	if game.phase != game.VENT: return to
	for at in beams(game):
		if from <= at-34. and to > at-34. and duck <= 0.: return at-34.
	return to

func advance(game, delta: float):
	notice_time = maxf(0.,notice_time-delta)
	duck = maxf(0.,duck-delta)
	if not has(game,game.phase): return
	if game.phase == game.CHAMBER and game.chamber.advance(game,delta): return
	var m = game.encounter
	if bed_time >= 0.: slide_under(game,delta)
	if game.phase == game.MORGUE and not tag_done and (game.papers.seen.has("tag") or game.x > game.to(940.)):
		tag_done = true
		arriving = .5
		tell("Хэн нэгэн ирж байна. Нуугд!",3.6)
	if game.phase == game.VENT and not present and game.x > game.to(420.): come(game,-60.)
	if arriving >= 0.:
		arriving -= delta
		if arriving < 0.: come(game,game.layout.width+160. if game.phase == game.MORGUE else -140.)
	m.in_front(game.phase == game.HOLDING and hiding_at > 0.)
	if pushing >= 0.: push(game,delta)
	# Vulnerable until the gate locks, so the room stays in view till then.
	# The movie takes over from the shut gate and owns the handoff.
	if gate >= 0.:
		gate += delta
		if gate >= GATE_TIME and game.phase == game.LIFT and not game.lift_scene.visible: game.lift_scene.start(GATE_TIME)
	if m.door_open > 0. and present and m.center < game.to(1400.): m.door_open = maxf(0.,m.door_open-delta*1.5)
	if not present:
		m.idle(delta)
		return
	sense(game,delta)
	move(game,delta)
	var gap: float = absf(game.x-m.center)
	if gate >= GATE_TIME: return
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
			plan = [[182.,165.,3.]]
		game.MORGUE:
			plan = [[game.to(1380.),260.,1.4],[game.to(850.),190.,2.4],[-320.,300.,0.]]
			tell("Гарах замаас ирж байна. Тэр алхааг шалаар мэдэрдэг. Шалнаас дээш гар!",5.)
		game.CHAMBER:
			hunting = false
			lost = 0.
			plan = game.chamber.rounds(game)
		_:
			plan = []
			hunting = true

func push(game, delta: float):
	game.walking = false
	pushing += delta
	if pushing >= PUSH_TIME:
		pushing = -1.
		game.set_room(game.MORGUE,150)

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
		elif m.crawler and game.phase in [game.MORGUE,game.CHAMBER] and not game.walking and absf(gap) > 90.:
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
		if gate >= GATE_TIME: goal = minf(goal-130.,game.to(850.))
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
				plan = [[game.to(1600.),170.,1.2],[182.,170.,2.4]]
				step = 0
			elif game.phase == game.CHAMBER:
				plan = game.chamber.rounds(game)
				step = 0
			else:
				present = false
				tell("Тэр явлаа.",2.5)

func prompts(game, at: Vector2):
	if entering_bed(): return
	if game.phase == game.POWER:
		if game.at_end(): game.prompt.show_at(at,"Цаашаа")
		elif game.x <= game.to(346.): game.prompt.show_at(at,"Буцах")
		if not game.saved_ready: game.caption(65,"Цааш аюултай. Багажийн өрөөний компьютерт явцаа хадгал",25,game.PALE)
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
		game.CHAMBER: game.chamber.prompts(game,at)
		game.HOLDING:
			if game.x >= game.to(1540.):
				if present: game.prompt.show_at(at,"Хаалга түлхэх")
				elif notice_time <= 0.: game.caption(65,"Орны дэргэдэх зургийг шалга",25,game.PALE)
			elif near_bed(game) and not present:
				game.show_item_hint(Vector2(344,580),"Зураг харах" if game.photo.solved else "Зураг эвлүүлэх" if game.papers.seen.has("letter") else "Захиа унших")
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
	if game.phase == game.HOLDING and (bed_time >= 0. or hiding_at == BED):
		var i := bed_frame()
		return [BED_SHEET,Rect2(i%8*480,floori(i/8.)*336,480,336),1.,3.,Color.WHITE]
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
	if game.phase == game.HOLDING and hiding_at > 0. and hiding_at != BED:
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
		var shut := smoothstep(0.,GATE_TIME,gate)
		var frame: Rect2 = game.layout.area(GATE)
		var step_x := (frame.size.x-32.)/12.
		for i in 13:
			var bar := frame.position.x+16.+i*step_x*shut
			game.draw_line(Vector2(bar,frame.position.y+14.),Vector2(bar,frame.end.y),Color("2c2026"),6.)
			if i > 0:
				for k in 4: game.draw_line(Vector2(bar-step_x*shut,frame.position.y+28.+k*98.),Vector2(bar,frame.position.y+105.+k*98.),Color("241a20"),3.)
	if pushing >= 0.:
		var c: Vector2 = game.layout.spot(Vector2(1660,430))
		game.draw_arc(c,24.,-PI*.5,-PI*.5+TAU*pushing/PUSH_TIME,32,game.AMBER,4.,true)
