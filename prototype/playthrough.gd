extends SceneTree
## The whole game in one run, on foot and by keys and mouse only, from the first wake-up to
## the last line (Claude, 2026-12-24). The other tests put him where they need him, so only
## this one can find a room that cannot be left. Prints the seconds each part takes a player
## who already knows the way. Reading and wandering come on top of that.
var game
var clock := 0.
var marks := []
var steps := 0
var failed := false

func _initialize():
	run.call_deferred()

func press(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	root.push_input(event,true)

func mouse(at: Vector2, down: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	root.push_input(event,true)

func drag(at: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)

func tick(dir := 0):
	game.advance(dir,1./60.)
	clock += 1./60.

func wait(seconds: float, dir := 0):
	for i in int(seconds*60.): tick(dir)

func check(ok: bool, what: String):
	steps += 1
	if ok or failed: return
	failed = true
	push_error("STUCK at %s · room %d · x %.0f · №%d" % [what,game.phase,game.x,game.character])
	print("FAIL: ",what)

func go(at: float, run := false):
	## Walk to a place in the present room's own coordinates.
	at = clampf(at,130.,game.layout.width-130.)
	game.running = run
	for i in 2400:
		if absf(game.x-at) < 5. or game.phase == game.CAUGHT: break
		tick(1 if at > game.x else -1)
	game.running = false
	check(absf(game.x-at) < 5.,"walking to %.0f" % at)

func to(old: float, run := false):
	go(game.to(old),run)

func use(room: int, what: String):
	press(KEY_E)
	wait(.1)
	check(game.phase == room,what)

func shut():
	wait(.7)
	press(KEY_ESCAPE)
	# The memory that comes back is part of the time.
	for i in 400:
		if not game.recall.active(): break
		tick()
	check(not game.pause.visible,"closing a page")

func read(id: String, at: float):
	to(at)
	press(KEY_E)
	check(game.papers.open == id,"reading "+id)
	shut()

func mark(what: String):
	marks.append([what,clock])
	# No page, menu or movie may be left open between two parts.
	check(not (game.pause.visible or game.map.visible or game.recall.visible or game.inventory.visible),"left open after "+what)

func wake():
	for i in 600:
		tick()
		if game.intro and game.intro.ready_to_rise(): break
	press(KEY_E)
	for i in 900:
		if not game.intro: break
		tick()
	check(not game.intro,"waking")

func badge(index: int, at: float):
	to(at)
	press(KEY_E)
	check(game.badge.visible and game.badge.current == index,"finding badge %d" % index)
	press(KEY_F)
	check(game.badge.collected.has(index),"taking badge %d" % index)

func dark_walk(until: float):
	## The rule of the dark: stand still while he is near.
	for i in 9000:
		if game.x <= until or game.phase == game.CAUGHT: break
		tick(0 if absf(game.encounter.center-game.x) < 235. else -1)
	check(game.phase != game.CAUGHT and game.x <= until,"crossing in the dark")

func second_man():
	wake()
	badge(2,1150)
	to(1660)
	press(KEY_E)
	check(game.badge.reader.visible,"the card reader")
	var from: Vector2 = game.badge.reader.START.get_center()
	mouse(from,true)
	drag(from+Vector2.DOWN*game.badge.reader.TRAVEL)
	mouse(from+Vector2.DOWN*game.badge.reader.TRAVEL,false)
	await create_timer(.7).timeout
	wait(4.)
	check(game.door.state == game.door.OPEN,"opening the hall door")
	go(1690.)
	use(game.STAIRS,"leaving the hall")
	mark("танхим")
	to(1650)
	use(game.WARD,"into the ward")
	to(245)
	press(KEY_E)
	press(KEY_S)
	check(game.hiding,"hiding behind the desk")
	press(KEY_G)
	for i in 1800:
		tick()
		if game.encounter.mode == game.encounter.SEARCH: break
	press(KEY_S)
	to(1650)
	use(game.WORKSHOP,"out of the ward")
	mark("тасаг")
	to(game.CHARGER_X)
	press(KEY_E)
	wait(game.CHARGE_TIME+.2)
	check(game.phone.visible,"charging the phone")
	wait(2.5)
	for i in 3:
		press(KEY_E)
		shut()
		press(KEY_DOWN)
	press(KEY_ESCAPE)
	check(game.phone.done(),"reading the phone")
	to(game.TERMINALS[game.WORKSHOP])
	press(KEY_S)
	check(game.run_saved,"saving")
	to(1700)
	use(game.POWER,"the unlocked door")
	mark("багажийн өрөө")
	go(9999)
	use(game.HOLDING,"down from the switch room")
	read("letter",560)
	press(KEY_E)
	var p = game.photo
	check(p.visible,"the torn photograph")
	for i in [1,2,3,5]:
		mouse(p.TRAY[i],true)
		for j in (4-p.turns[i])%4: press(KEY_R)
		mouse(p.target(i),false)
	check(p.playing,"mending the photograph")
	press(KEY_ESCAPE)
	press(KEY_S)
	for i in 3000:
		tick()
		if game.hiding and game.encounter.center < game.x-260.: break
	check(game.hiding,"hiding under the bed")
	wait(2.)
	press(KEY_S)
	to(1600)
	press(KEY_E)
	wait(3.)
	check(game.phase == game.MORGUE,"out of №17's room")
	mark("№17-гийн өрөө")
	read("tag",790)
	press(KEY_S)
	for i in 4000:
		tick()
		if game.lower.tag_done and not game.lower.present and game.lower.arriving < 0.: break
	check(game.hiding,"up on the tray")
	press(KEY_S)
	go(9999)
	use(game.CHAMBER,"out of the morgue")
	mark("морг")
	go(1190)
	check(absf(game.x-1190.) < 6.,"up to the pit")
	go(1000)
	press(KEY_E)
	check(game.papers.open == "ring","the ring's rules")
	shut()
	for i in 3000:
		# №09 is near: stand still. Otherwise back to the ring.
		if game.chamber.near(game,832.,60.) or game.phase == game.CAUGHT: break
		tick(-1 if not game.lower.present or absf(game.encounter.center-game.x) > 520. else 0)
	press(KEY_E)
	wait(1.4)
	check(game.chamber.past,"the evening before")
	go(1000)
	press(KEY_E)
	check(game.chamber.choosing,"the valves")
	press(KEY_E)
	go(2202)
	press(KEY_E)
	check(not game.chamber.tuned and game.chamber.burnt == [3],"the wrong valve burns")
	go(1000)
	press(KEY_E)
	press(KEY_E)
	check(game.chamber.holding == 5,"five beats")
	go(2202)
	press(KEY_E)
	wait(1.)
	press(KEY_E)
	wait(1.4)
	check(not game.chamber.past and game.chamber.tuned,"back after the blast")
	go(2460)
	use(game.VENT,"through the shutter")
	mark("туршилтын камер")
	game.running = true
	for i in 1800:
		for beam in game.lower.beams(game):
			if game.x > beam-110. and game.x < beam-34. and game.lower.duck <= 0.: press(KEY_S)
		tick(1)
		if game.phase != game.VENT: break
	check(game.phase == game.CRYO,"through the duct")
	game.running = false
	mark("агаарын хонгил")
	go(1860)
	press(KEY_E)
	check(game.papers.open == "cold","the brake's rules")
	shut()
	go(760)
	press(KEY_E)
	check(game.cryo.open,"the vessels")
	for pair in [[0,1],[1,2],[2,0],[1,2],[0,1],[1,2],[2,0]]:
		for at in pair:
			while game.cryo.chosen != at: press(KEY_RIGHT)
			press(KEY_E)
		wait(1.8)
	check(game.cryo.solved and not game.cryo.open,"four and four")
	mark("хүйтэн өрөө")
	go(9999)
	use(game.LIFT,"to the lift")
	to(1200,true)
	press(KEY_E)
	wait(1.6)
	check(game.lift_scene.visible,"the lift")
	press(KEY_SPACE)
	check(game.character == 1,"changing over")
	clock += 13.6  # the lift movie
	mark("лифт")

func first_man():
	wake()
	badge(1,706)
	go(264)
	press(KEY_E)
	check(game.papers.open == "order","the order on the desk")
	shut()
	go(game.TERMINALS[game.EXIT])
	press(KEY_S)
	check(game.run_saved,"saving as №1")
	go(1690.)
	use(game.STAIRS,"leaving the hall again")
	to(1200)
	press(KEY_E)
	check(game.route.tried,"trying the upper door")
	to(1650)
	use(game.WARD,"the ward again")
	to(320)
	press(KEY_E)
	check(game.route.reading,"the report")
	shut()
	mark("№1 танхим, тайлан")
	# №2's own glass on the floor calls the creature over.
	for i in 600:
		if game.route.crunch > 0.: break
		tick(-1)
	to(245)
	press(KEY_S)
	for i in 1800:
		tick()
		if game.encounter.mode == game.encounter.SEARCH: break
	press(KEY_S)
	to(1650)
	use(game.WORKSHOP,"the workshop again")
	go(game.route.ACT.x)
	press(KEY_E)
	check(game.papers.open == "act","the act")
	shut()
	to(1700)
	use(game.POWER,"the switch room")
	to(game.route.LEVER_X)
	press(KEY_E)
	var panel = game.panel
	for i in [3,0,2,1,2,4]:
		var at: Vector2 = panel.OFFSET+panel.AREAS[i].get_center()*panel.SCALE
		mouse(at,true)
		mouse(at,false)
	check(game.route.power,"the fuses")
	wait(2.)
	go(game.route.LOG.x)
	press(KEY_E)
	check(game.papers.open == "log","the log")
	shut()
	to(300)
	use(game.WORKSHOP,"back from the switch room")
	to(game.TERMINALS[game.WORKSHOP])
	press(KEY_S)
	to(250)
	use(game.WARD,"the dark ward")
	mark("цахилгаан")
	dark_walk(game.to(170.))
	use(game.STAIRS,"out of the dark ward")
	to(1200)
	use(game.REST,"upstairs")
	mark("харанхуй тасаг")
	read("tea",900)
	to(1600)
	use(game.CANTEEN,"the canteen")
	read("stop",300)
	read("card",1147)
	go(9999)
	use(game.CHRONO,"the clock room")
	go(9999)
	press(KEY_E)
	check(game.phase == game.CHRONO,"the magnetic lock holds")
	go(1040)
	press(KEY_E)
	check(game.chrono.open,"the pendulums")
	for key in [KEY_UP,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_DOWN,KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_UP]:
		press(key)
		wait(.5)
	for i in 1200:
		if game.chrono.solved: break
		tick()
	check(game.chrono.solved and not game.chrono.open,"all clocks in step")
	go(2170)
	press(KEY_E)
	mark("цагийн өрөө")
	go(9999)
	use(game.ARCHIVE,"the archive")
	go(455)
	press(KEY_E)
	check(game.papers.open == "places","where they stood")
	shut()
	go(960)
	press(KEY_E)
	check(game.papers.open == "file17","№17's file")
	shut()
	go(1770)
	press(KEY_E)
	check(game.archive.open,"the board")
	for i in 5:
		# Bring whoever belongs here from where he stands now.
		var a = game.archive
		while a.slot != a.order.find(a.RIGHT[i]): press(KEY_RIGHT if a.slot < a.order.find(a.RIGHT[i]) else KEY_LEFT)
		press(KEY_E)
		while a.slot > i: press(KEY_LEFT)
		press(KEY_E)
		wait(1.)
		if a.solved: break
	check(game.archive.solved and not game.archive.open,"all five in place")
	mark("архив")
	go(9999)
	use(game.OFFICE,"the office")
	read("diary",1066)
	to(820)
	press(KEY_E)
	for key in [KEY_0,KEY_1,KEY_1,KEY_8,KEY_E]: press(key)
	check(game.upper.tape,"the safe")
	go(9999)
	use(game.CONTROL,"the control room")
	to(1500)
	press(KEY_E)
	for i in 7: press(KEY_LEFT)
	for i in 2: press(KEY_DOWN)
	check(game.beats.form_read,"the torn form")
	wait(5.)
	shut()
	to(game.ControlRoom.SCREEN.x)
	press(KEY_E)
	check(game.deck.open,"the tape deck")
	for key in [KEY_0,KEY_2,KEY_1,KEY_2,KEY_E]: press(key)
	check(game.deck.open and not game.deck.cued,"the hall's own time shows nothing")
	for i in 3: press(KEY_LEFT)
	for key in [KEY_0,KEY_2,KEY_0,KEY_5]: press(key)
	wait(1.)
	press(KEY_E)
	wait(.6)
	check(game.recording != null and game.recording.visible,"Camera 03")
	game.recording._process(9.8)
	clock += 9.8
	wait(.2)
	check(game.gun_state == game.Gun.ON_FLOOR,"seeing who shot them")
	mark("дээд давхар")
	to(game.ControlRoom.DOOR_X)
	use(game.OFFICE,"back into the dark office")
	to(320)
	use(game.ARCHIVE,"back through the archive")
	go(200)
	use(game.CHRONO,"back through the clock room")
	go(200)
	use(game.CANTEEN,"back into the canteen")
	dark_walk(160.)
	use(game.REST,"past №17")
	to(180)
	use(game.STAIRS,"down again")
	to(500)
	use(game.EXIT,"the hall")
	mark("харанхуй буцах зам")
	go(game.PISTOL_POS.x)
	press(KEY_E)
	var path = game.time_stairs
	check(path.visible,"№2 on the time stairs")
	for i in 2:
		press(KEY_T)
		press(KEY_D)
		wait(1.2)
	for i in 1200:
		if path.past: break
		tick()
	wait(.3)
	press(KEY_D)
	wait(1.2)
	press(KEY_T)
	press(KEY_E)
	check(not path.visible,"off the time stairs")
	mark("цагийн шат")
	press(KEY_G)
	for i in 1200:
		tick()
		if game.duel.ready(game): break
	press(KEY_G)
	for i in 600:
		tick()
		if game.duel.finished(): break
	check(game.duel.finished(),"the shot")
	go(game.ending.STONE.x)
	press(KEY_E)
	wait(6.)
	check(game.ending.taken,"taking the stone")
	press(KEY_E)
	go(1690.)
	use(game.STAIRS,"out with the stone")
	to(1200)
	use(game.ECHO,"the echo room")
	go(400)
	press(KEY_E)
	check(game.papers.open == "echo","the warning")
	shut()
	go(560)
	wait(2.)
	go(940)
	for i in 600:
		if game.echo.up[0] > .9: break
		tick()
	check(game.echo.up[0] > .9,"the first gate held by the echo")
	go(1240)
	wait(1.5)
	go(1720)
	for i in 600:
		if game.echo.up[1] >= 1.: break
		tick()
	check(game.echo.up[1] >= 1.,"the second gate held by both")
	go(9999)
	mark("цуурайн өрөө")
	use(game.ESCAPE,"the emergency stairs")
	to(game.ending.GATE_X)
	use(game.FINALE,"the gate")
	wait(30.)
	check(game.ending.time >= game.ending.DONE,"the last line")
	mark("төгсгөл")

func run():
	game = load("res://hall.tscn").instantiate()
	game.save_path = "user://test_playthrough.json"
	root.add_child(game)
	game.set_process(false)
	game.reset()
	await second_man()
	first_man()
	var last := 0.
	for part in marks:
		print("%6.0f s  %s" % [part[1]-last,part[0]])
		last = part[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await create_timer(.1).timeout
	if not failed: print("PASS: played through in %d:%02d, %d checks" % [int(clock)/60,int(clock)%60,steps])
	quit(1 if failed else 0)
