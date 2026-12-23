extends SceneTree
## Lower floor (hide, climb, run, lift), upper floor (papers, safe, tape) and the goals.
var game

func _initialize():
	run.call_deferred()

func press(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	root.push_input(event, true)

func wait(seconds: float, dir := 0):
	for i in int(seconds*60.): game.advance(dir,1./60.)

func walk_to(old: float, run := false):
	var at: float = game.to(old) if old < 1690. else game.layout.width-140.
	game.running = run
	for i in 1200:
		if absf(game.x-at) < 5. or game.phase == game.CAUGHT: break
		game.advance(1 if at > game.x else -1,1./60.)
	game.running = false

func goal() -> String:
	game.advance(0,1./60.)
	return game.tasks.history[game.character].back()[0]

func enter(room: int, at := 150.):
	game.papers.reset()
	game.lower.tag_done = false
	game.set_room(room,at)

func click(at:Vector2, down:bool):
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event,true)

func solve():
	var p = game.photo
	press(KEY_E)
	assert(p.visible and not game.lower.present)
	var start:float = game.x
	wait(1.,1)
	assert(game.x == start)
	click(p.TRAY[1],true)
	click(p.target(1),false)
	assert(p.placed.size() == 2) # wrong rotation
	for i in [1,2,3,5]:
		click(p.TRAY[i],true)
		assert(p.drag == i)
		for j in (4-p.turns[i])%4: press(KEY_R)
		click(p.target(i),false)
		assert(i in p.placed)
		if i == 1:
			press(KEY_ESCAPE)
			assert(not p.visible and not game.lower.present)
			press(KEY_E)
			assert(p.visible and i in p.placed)
	assert(p.playing and p.movie.is_playing())
	press(KEY_ESCAPE)
	assert(not p.visible and game.lower.present and game.encounter.door_open == 1.)
	assert(game.encounter.center == 2005. and not game.pause.visible)

func lift(run: bool) -> bool:
	enter(game.LIFT,170.)
	walk_to(1200.,run)
	if game.phase != game.LIFT: return false
	press(KEY_E)
	for i in 600:
		game.advance(0,1./60.)
		if game.lower.gate >= 1.4:
			assert(game.lift_scene.visible and game.lift_scene.movie.is_playing())
			press(KEY_ESCAPE)
			assert(game.lift_scene.movie.paused)
			press(KEY_ESCAPE)
			assert(not game.lift_scene.movie.paused)
			press(KEY_SPACE)
			return game.character == 1 and not game.lift_scene.visible
		if game.phase == game.CAUGHT: return false
	return false

func chase(run: bool, duck: bool) -> bool:
	## True when he comes out of the duct alive.
	enter(game.VENT)
	game.running = run
	for i in 1500:
		for beam in game.lower.beams(game):
			if duck and game.x > beam-110. and game.x < beam-34. and game.lower.duck <= 0.: press(KEY_S)
		game.advance(1,1./60.)
		if game.phase != game.VENT: break
	game.running = false
	return game.phase == game.CRYO

func run():
	game = load("res://hall.tscn").instantiate()
	game.recall.quick = true
	game.save_path = "user://test_floors.json"
	root.add_child(game)
	game.set_process(false)
	game.reset()
	game.intro = null
	assert(goal() == "Танхимаас гар")
	game.badge.collected.append(2)
	assert(goal() == "Уншигчид зөв үнэмлэх уншуул")
	game.door.state = game.door.OPEN
	assert(goal() == "Утсаа цэнэглэх газар ол")
	game.set_room(game.WARD,245)
	assert(goal() == "Тасгаар чимээгүй өнгөр")
	game.set_room(game.STAIRS,1600)
	assert(goal() == "Утсаа цэнэглэх газар ол")
	game.set_room(game.WORKSHOP,1700)
	assert(goal() == "Утсаа цэнэглэ")
	game.charge_time = 9.
	assert(not game.phone.done())
	for i in 3: game.phone.read.append(i)
	press(KEY_E)
	assert(game.phase == game.POWER and game.lower.unlocked and goal() == "Танхимд буцах өөр зам ол")
	game.x = game.layout.width-150.
	press(KEY_E)
	# №17's room. He comes home through the very door that leads out.
	assert(game.phase == game.HOLDING and game.encounter.visible and not game.encounter.crawler)
	walk_to(560.)
	press(KEY_E)
	assert(game.papers.open == "letter")
	wait(1.)
	press(KEY_ESCAPE)
	assert(game.papers.open == "" and not game.pause.visible and game.lower.arriving < 0.)
	walk_to(1700.)
	press(KEY_E)
	wait(4.)
	assert(game.phase == game.HOLDING and not game.lower.present)
	walk_to(560.)
	solve()
	press(KEY_S)
	assert(game.lower.approaching_bed and not game.hiding)
	wait(2.,-1)
	assert(game.lower.bed_time > 0. and not game.hiding)
	assert(game.lower.pose(game)[0] == game.lower.BED_SHEET)
	press(KEY_S)
	press(KEY_G)
	press(KEY_E)
	assert(game.lower.entering_bed() and game.papers.open == "")
	var at_bed:float = game.lower.bed_time
	press(KEY_ESCAPE)
	wait(.5)
	assert(game.lower.bed_time == at_bed)
	press(KEY_ESCAPE)
	wait(2.5)
	assert(game.hiding and game.x == game.lower.BED)
	assert(game.encounter.center < 2005. and game.lower.bed_frame() == 92)
	for i in 1500:
		if game.lower.present and game.encounter.center < game.x-260.: break
		game.advance(0,1./60.)
	assert(game.phase == game.HOLDING and game.lower.present and not game.lower.hunting)
	assert(not game.encounter.show_behind_parent)
	press(KEY_S)
	game.advance(0,1./60.)
	assert(game.encounter.show_behind_parent)
	walk_to(1600.)
	press(KEY_E)
	wait(2.2)
	assert(game.phase == game.MORGUE and game.encounter.crawler)
	enter(game.HOLDING,560.)
	game.lower.after_photo(game)
	game.encounter.center = game.x+190.
	press(KEY_S)
	wait(1.)
	assert(game.phase == game.CAUGHT and not game.hiding)
	wait(3.)
	# Not hiding is fatal in both rooms, however fast he goes.
	for room in [game.HOLDING,game.MORGUE]:
		for run in [false,true]:
			for pause in [0.,1.,4.]:
				enter(room)
				if room == game.HOLDING: game.lower.after_photo(game)
				wait(pause)
				game.running = run
				for i in 1800:
					game.advance(1,1./60.)
					if i%10 == 0 and game.x > game.to(1540.): press(KEY_E)
					if game.phase != room: break
				game.running = false
				assert(game.phase == game.CAUGHT)
	enter(game.HOLDING,560.)
	game.lower.after_photo(game)
	wait(20.)
	assert(game.phase == game.CAUGHT)
	wait(3.)
	assert(game.scare.voice.stream == game.scare.FACES.a[2])
	# Long rooms: the camera follows, stops at both walls, and the glass stays where it is.
	enter(game.MORGUE)
	assert(game.layout.width > 2300. and game.layout.cam == 0. and game.position.x == 0.)
	game.x = game.lower.CABINET.x
	press(KEY_E)
	assert(game.papers.open == "stock")
	press(KEY_ESCAPE)
	game.lower.tag_done = true
	for i in 700: game.advance(1,1./60.)
	assert(game.x == game.layout.width-125. and absf(game.layout.cam-(game.layout.width-1860.)) < 1.)
	assert(game.position.x+game.pause.position.x == 0. and game.position.x+game.scare.position.x == 0.)
	for room in game.layout.PICTURES:
		var data: Dictionary = game.layout.DATA.data[room]
		assert(data.width == game.layout.PICTURES[room].get_width() and data.width > 2300)
	# Morgue: the crawler feels steps. The empty tray is off the floor, so is the trolley.
	for spot in [790.,1450.]:
		enter(game.MORGUE)
		walk_to(790.)
		press(KEY_E)
		assert(game.papers.open == "tag")
		press(KEY_E)
		game.advance(0,.02)
		walk_to(spot,true)
		press(KEY_S)
		assert(game.hiding)
		for i in 3600:
			game.advance(0,1./60.)
			if game.lower.tag_done and not game.lower.present and game.lower.arriving < 0.: break
		assert(game.phase == game.MORGUE and not game.lower.present)
		press(KEY_S)
		walk_to(1700.)
		press(KEY_E)
		assert(game.phase == game.CHAMBER)
	enter(game.MORGUE)
	walk_to(1100.)
	wait(3.,1)
	wait(6.,-1)
	assert(game.phase == game.CAUGHT)
	wait(3.)
	assert(game.scare.voice.stream == game.scare.FACES.b[2] and not game.scare.active())
	# The duct has to be run. Walking is too slow, with or without ducking.
	assert(not chase(false,true))
	assert(chase(true,true))
	assert(goal() == "Лифтний тоормосыг сулла")
	assert(not chase(true,false))
	assert(lift(true))
	assert(game.character == 1 and game.intro and game.phase == game.EXIT)
	game.reset()
	game.intro = null
	enter(game.LIFT,170.)
	wait(12.)
	assert(game.phase == game.CAUGHT)
	# Upper floor. The code is a birthday, found on the way.
	game.reset()
	game.begin_first()
	game.intro = null
	assert(goal() == "Энд юу болсныг сана")
	game.recall.learn("order")
	assert(goal() == "Дээд давхрын архивт хүр")
	game.route.tried = true
	assert(goal() == "Дээд давхарт тэжээл залга")
	game.route.power = true
	assert(goal() == "Дээд давхарт гар")
	game.badge.collected.append(1)
	game.set_room(game.STAIRS,1200)
	press(KEY_E)
	assert(game.phase == game.REST and goal() == "Камер 03-ын хальсыг ол")
	for stop in [[900.,"tea"],[1234.,""]]:
		game.x = game.to(stop[0])
		press(KEY_E)
		assert(game.papers.open == stop[1])
		press(KEY_E if stop[1] != "" else KEY_UP)
	assert(game.subtitle.text.contains("Тавуулаа"))
	game.x = game.to(1600)
	press(KEY_E)
	assert(game.phase == game.CANTEEN)
	for stop in [[300.,"stop"],[1147.,"card"]]:
		game.x = game.to(stop[0])
		press(KEY_E)
		assert(game.papers.open == stop[1])
		press(KEY_ESCAPE)
	check_chrono()
	assert(game.phase == game.OFFICE)
	game.x = game.layout.width-150.
	press(KEY_E)
	game.x = game.to(game.ControlRoom.SCREEN.x)
	press(KEY_E)
	assert(game.phase == game.CONTROL and not game.recording)
	game.x = game.to(game.ControlRoom.DOOR_X)
	press(KEY_E)
	assert(game.phase == game.OFFICE)
	game.x = game.to(820)
	press(KEY_E)
	assert(game.upper.safe)
	for key in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_E]: press(key)
	assert(game.upper.safe and not game.upper.tape and game.upper.wrong > 0.)
	press(KEY_ESCAPE)
	assert(not game.upper.safe and not game.pause.visible)
	press(KEY_E)
	game.upper.slot = 0
	for key in [KEY_0,KEY_1,KEY_1,KEY_8,KEY_E]: press(key)
	assert(game.upper.tape and not game.upper.safe and goal() == "Хальсыг хяналтын өрөөнд үз")
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	game.SaveGame.apply(game,data)
	assert(game.upper.tape and game.papers.seen.has("card") and goal() == "Хальсыг хяналтын өрөөнд үз")
	assert(game.tasks.history[1].size() >= 4)
	game.set_room(game.CONTROL,game.ControlRoom.SCREEN.x)
	press(KEY_E)
	check_deck()
	assert(game.recording)
	game.close_recording()
	game.gun_state = game.Gun.ON_FLOOR
	assert(goal() == "Танхимд буцаж, түүний бууг ол")
	game.x = game.to(game.ControlRoom.DOOR_X)
	press(KEY_E)
	assert(game.phase == game.OFFICE and game.upper.dark(game))
	check_dark_way()
	check_name()
	check_map()
	check_recall()
	check_ways_out()
	check_bag()
	check_doorways()
	check_photo_kept()
	check_chamber()
	check_echo()
	check_cryo()
	check_goal_texts()
	game.queue_free()
	await create_timer(.1).timeout
	print("PASS: goals, letter, photo, arrival, bed, curtain, sticking door, crawler, tray, trolley, duct, lift, papers, safe, tape, save, map, memories, ways out, bag, sealed pages, warning, dark way back, photo kept, clock room, tape deck, the name, test chamber, echo room, archive, cold room")
	quit()

func check_map():
	## M stops the game and shows only what this character has seen and knows.
	var map = game.map
	game.papers.reset()
	game.gun_state = game.Gun.HIDDEN
	game.set_room(game.OFFICE,900.)
	press(KEY_M)
	assert(map.visible and map.level == 2 and map.been(game.OFFICE) and not map.been(game.ESCAPE))
	var at: float = game.x
	wait(.5,1)
	assert(game.x == at)
	press(KEY_UP)
	assert(map.level == 2)
	for i in 3: press(KEY_DOWN)
	assert(map.level == 0)
	press(KEY_ESCAPE)
	assert(not map.visible and not game.pause.visible)
	wait(.3,1)
	assert(game.x > at)
	assert(map.target()[0] == game.CONTROL)
	var known: int = map.visited[1].size()
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	map.reset()
	game.SaveGame.apply(game,data)
	assert(map.visited[1].size() == known and map.been(game.OFFICE))
	# Every room has a place on the plan, inside the paper, and none cover each other.
	for a in map.plan:
		assert(Rect2(40,40,1400,640).encloses(map.box(a)))
		for b in map.plan:
			assert(a == b or map.plan[a][0] != map.plan[b][0] or not map.box(a).intersects(map.box(b)))
	# Every hand-written word can be drawn.
	for word in ["КАРТ","ЦЭНЭГ","УТАС","ТҮЛХЭХ","БУЦАХ","АРХИВ","ТЭЖЭЭЛ","ХАЛЬС","КАМЕР","БУУ","ЧУЛУУ","ГАРЦ","ЧИМЭЭ!","АЛХАА!"]:
		for letter in word: assert(map.HAND.has(letter))

func check_recall():
	## Each man remembers from his own source, once, and can read the page again.
	var recall = game.recall
	recall.reset()
	recall.quick = false
	game.papers.reset()
	game.tasks.reset()
	game.route.reset()
	game.upper.reset()
	game.gun_state = game.Gun.HIDDEN
	game.set_room(game.EXIT,900.)
	assert(goal() == "Энд юу болсныг сана")
	game.x = 264.
	press(KEY_E)
	assert(game.papers.open == "order")
	press(KEY_ESCAPE)
	assert(recall.active() and recall.knows("order") and game.papers.open == "")
	var at: float = game.x
	wait(1.,1)
	assert(game.x == at)
	press(KEY_E)
	wait(.7)
	assert(not recall.active() and goal() == "Дээд давхрын архивт хүр")
	press(KEY_E)
	press(KEY_ESCAPE)
	assert(not recall.active())  # remembered only once
	for stop in [[game.WORKSHOP,game.route.ACT.x,"act"],[game.POWER,game.route.LOG.x,"log"]]:
		game.set_room(stop[0],500.)
		game.x = stop[1]
		press(KEY_E)
		assert(game.papers.open == stop[2])
		press(KEY_ESCAPE)
		wait(5.)
		assert(recall.knows(stop[2]) and not recall.active())
	press(KEY_N)
	assert(recall.listing)
	press(KEY_E)
	assert(not recall.listing and game.papers.open == "order")
	press(KEY_ESCAPE)
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	recall.reset()
	game.SaveGame.apply(game,data)
	assert(recall.known[1].size() == 3 and recall.known[2].is_empty())
	# №2 gets nothing from paper; his memory is in the phone.
	game.character = 2
	recall.after("order")
	assert(recall.known[2].is_empty())
	# Every page exists, fits its sheet, and every memory has a room on the map.
	for id in game.papers.TEXTS:
		for line in game.papers.TEXTS[id]:
			assert(game.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x <= 640.)
	for who in recall.facts:
		for id in recall.facts[who]:
			assert(game.map.plan.has(recall.facts[who][id][1]))
			assert(game.font.get_string_size(recall.facts[who][id][2],HORIZONTAL_ALIGNMENT_LEFT,-1,23).x <= 720.)

func check_ways_out():
	## Faults found by playing it wrong on purpose (the mechanics tester, 2026-12-23).
	# №2 took every card. №1 still finds the one that opens the archive.
	game.reset()
	game.intro = null
	game.badge.collected.assign([0,1,2,3,4])
	game.run_saved = true
	game.begin_first()
	game.intro = null
	var found := []
	for at in range(125,1735,10):
		game.x = float(at)
		var card: int = game.nearby_badge()
		if card >= 0 and card not in found: found.append(card)
	assert(found == [game.route.ARCHIVE_CARD])
	assert(not game.run_saved)  # his own beginning, not №2's save
	assert(game.map.target()[0] == game.EXIT)
	# Coming back into the lit ward he has time to see it and step out again.
	game.set_room(game.WARD,1560)
	assert(absf(game.encounter.center-game.x) > 900.)
	wait(3.)
	assert(game.phase == game.WARD)
	game.x = game.to(1620.)
	press(KEY_E)
	assert(game.phase == game.WORKSHOP)
	# A page opened from the pause menu would freeze the ending.
	game.recall.learn("order")
	game.phase = game.FINALE
	game.pause.open()
	press(KEY_N)
	press(KEY_M)
	assert(game.pause.visible and not game.recall.visible and not game.map.visible)
	press(KEY_ESCAPE)
	assert(not game.pause.visible)
	game.reset()

func check_bag():
	## One flask in the hand, two in the bag. They can be carried down and used there.
	game.reset()
	game.intro = null
	var bag = game.inventory
	game.set_room(game.WARD,245)
	for i in 5: press(KEY_E)
	assert(game.glass.state == game.Glass.HELD and game.bag_flasks == 2 and game.ward_flasks == 0)
	press(KEY_I)
	assert(bag.items.count(bag.FLASK) == 1 and bag.items.count(bag.STORED) == 2)
	bag.selected = bag.items.find(bag.FLASK)
	press(KEY_ENTER)
	assert(game.bag_flasks == 2 and game.glass.state == game.Glass.HELD)  # full
	bag.selected = bag.items.find(bag.STORED)
	press(KEY_ENTER)
	assert(game.bag_flasks == 2)  # the hand is full
	press(KEY_ESCAPE)
	press(KEY_G)
	wait(2.5)
	press(KEY_I)
	bag.selected = bag.items.find(bag.STORED)
	press(KEY_ENTER)
	assert(bag.visible and game.bag_flasks == 1 and game.glass.state == game.Glass.HELD and bag.items[bag.selected] == bag.FLASK)
	press(KEY_ENTER)
	assert(game.bag_flasks == 2 and game.glass.state == game.Glass.DESK)
	press(KEY_ESCAPE)
	# Saved and loaded with everything in it.
	game.set_room(game.WORKSHOP,900.)
	game.papers.read("letter")
	press(KEY_ESCAPE)
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	game.reset()
	assert(game.bag_flasks == 0)
	game.SaveGame.apply(game,data)
	assert(game.bag_flasks == 2)
	press(KEY_I)
	press(KEY_Q)
	assert(bag.tab == 2)
	var ids: Array = game.papers.TEXTS.keys()
	bag.selected = bag.items.find(bag.PAPER_ID+ids.find("letter"))
	assert(bag.selected >= 0)
	press(KEY_ENTER)
	assert(game.papers.open == "letter" and not bag.visible)
	press(KEY_ESCAPE)
	assert(game.papers.NAMES.size() == ids.size())
	# In №17's room a flask turns him round and keeps him there.
	enter(game.HOLDING,1330.)
	game.lower.after_photo(game)
	press(KEY_S)
	for i in 1500:
		if game.lower.present and game.encounter.center < game.x-260.: break
		game.advance(0,1./60.)
	press(KEY_G)
	assert(game.glass.state == game.Glass.HELD and game.bag_flasks == 1)
	press(KEY_G)
	wait(1.6)
	assert(game.lower.lure_at >= 0. or game.lower.rest > 0.)
	assert(game.hiding and not game.lower.hunting and game.glass.impact.x < game.x)
	# The younger man has no flasks.
	game.begin_first()
	assert(game.bag_flasks == 0)
	game.reset()

func check_doorways():
	## Moments when a page could be opened and never closed again (mechanics tester, 2026-12-24).
	game.reset()
	game.intro = null
	enter(game.HOLDING,560.)
	game.lower.after_photo(game)
	press(KEY_S)
	wait(.5)
	assert(game.lower.entering_bed())
	for code in [KEY_M,KEY_N]:
		press(KEY_ESCAPE)
		press(code)
		assert(game.pause.visible and not game.map.visible and not game.recall.visible)
		press(KEY_ESCAPE)
	assert(not game.pause.visible)
	# He passes the bed. Only then can the curtain be reached, on foot.
	for i in 1500:
		if game.hiding and game.encounter.center < game.x-260.: break
		game.advance(0,1./60.)
	press(KEY_S)
	walk_to(1330.)
	press(KEY_S)
	assert(game.hiding and game.phase == game.HOLDING and absf(game.x-game.to(1330.)) < 1.)
	# The lift: seen in the room until the gate is shut, and no pages in between.
	game.reset()
	game.intro = null
	enter(game.LIFT,1200.)
	game.phone.read.assign([0,1,2])
	press(KEY_E)
	wait(.5)
	assert(game.lower.gate > 0. and not game.lift_scene.visible)
	press(KEY_ESCAPE)
	press(KEY_N)
	assert(game.pause.visible and not game.recall.visible)
	press(KEY_ESCAPE)
	wait(1.)
	assert(game.lift_scene.visible)
	press(KEY_SPACE)
	assert(game.character == 1)
	# The warning counts only a save that has the phone and its notes in it.
	game.reset()
	game.intro = null
	game.x = game.TERMINALS[game.EXIT]
	assert(game.save_game() and game.run_saved and not game.saved_ready)
	for i in 3: game.phone.read.append(i)
	game.charge_time = 9.
	game.set_room(game.WORKSHOP,900.)
	assert(game.save_game() and game.saved_ready)
	assert(game.load_game() and game.saved_ready)
	game.reset()
	assert(not game.saved_ready)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))


func through_canteen(careful: bool) -> bool:
	## Careful: walk, stop when he is near, walk on when he has gone by.
	game.x = game.to(200)
	press(KEY_E)
	assert(game.phase == game.ARCHIVE and game.upper.dark(game))
	game.x = 200.
	press(KEY_E)
	assert(game.phase == game.CHRONO and game.upper.dark(game) and not game.encounter.visible)
	game.x = 200.
	press(KEY_E)
	assert(game.phase == game.CANTEEN and game.encounter.visible)
	assert(absf(game.encounter.center-game.x) > 900.)
	for i in 6000:
		var gap: float = game.encounter.center-game.x
		var near: bool = absf(gap) < 300. and gap*game.encounter.heading < 0.
		var dir := 0 if careful and (near or absf(gap) < 230.) else -1
		game.advance(dir,1./60.)
		if game.phase == game.CAUGHT: return false
		if game.at_start():
			print("canteen crossed in %.1f s" % (i/60.))
			press(KEY_E)
			return game.phase == game.REST
	return false

func check_dark_way():
	## Camera 03 has been seen. №17 is in the canteen, and the lights are out.
	assert(not through_canteen(false))
	game.scare.stop()
	assert(game.retry_text("E").contains("Дахин"))
	press(KEY_E)
	assert(game.phase == game.CANTEEN and game.gun_state == game.Gun.ON_FLOOR and game.upper.tape)
	assert(game.x > game.layout.width*.5 and game.encounter.center < 600.)
	game.set_room(game.OFFICE,300)
	assert(through_canteen(true))
	assert(game.upper.dark(game) and not game.encounter.visible and game.upper.retry.is_empty())
	# Without the recording the room is dark but empty.
	game.gun_state = game.Gun.HIDDEN
	game.set_room(game.CANTEEN,9999)
	assert(game.upper.dark(game) and not game.encounter.visible)
	game.gun_state = game.Gun.ON_FLOOR

func check_chrono():
	game.x = game.layout.width-150.
	press(KEY_E)
	assert(game.phase == game.CHRONO and not game.chrono.solved)
	game.x = game.layout.width-150.
	press(KEY_E)
	assert(game.phase == game.CHRONO)  # the lock holds
	game.x = 1040.
	press(KEY_E)
	assert(game.chrono.open)
	press(KEY_ESCAPE)
	assert(not game.chrono.open and not game.pause.visible)
	press(KEY_E)
	# Left alone, or with one bob wrong, they never agree.
	game.chrono.hung = [1,4,3]
	wait(12.)
	assert(not game.chrono.solved)
	press(KEY_LEFT)
	press(KEY_UP)
	wait(8.)
	assert(game.chrono.solved and not game.chrono.open)
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	game.SaveGame.apply(game,data)
	assert(game.chrono.solved and game.phase == game.CHRONO)
	game.x = game.layout.width-150.
	press(KEY_E)
	check_archive()

func check_archive():
	var a = game.archive
	assert(game.phase == game.ARCHIVE)
	game.x = game.layout.width-150.
	press(KEY_E)
	assert(game.phase == game.ARCHIVE)
	game.x = 1770.
	press(KEY_E)
	assert(a.open and a.order != a.RIGHT)
	a.order = [0,3,2,4,1]
	a.slot = 3
	press(KEY_E)
	press(KEY_E)
	assert(a.open and not a.solved)  # picked up and put back
	press(KEY_E)
	press(KEY_RIGHT)
	assert(a.order == a.RIGHT and not a.solved)  # still in his hand
	press(KEY_E)
	assert(a.solved and not a.open)
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	game.SaveGame.apply(game,data)
	assert(a.solved and game.phase == game.ARCHIVE)
	# №17 goes by between him and the camera, once, and is not something he can meet.
	assert(game.front.passer != null)
	wait(13.)
	assert(game.front.passer == null and game.phase == game.ARCHIVE)
	game.x = game.layout.width-150.
	press(KEY_E)
	game.x = game.to(game.TERMINALS[game.OFFICE])
	press(KEY_S)
	assert(game.phase == game.OFFICE and game.run_saved and game.load_game() and a.solved and game.phase == game.OFFICE)

func check_cryo():
	var c = game.cryo
	enter(game.CRYO,290.)
	game.x = game.layout.width-150.
	press(KEY_E)
	assert(game.phase == game.CRYO and not c.solved)
	game.x = 760.
	press(KEY_E)
	assert(c.open)
	c.pour(0,1)
	assert(c.level == [3,5,0])
	c.pour(0,1)
	assert(c.level == [3,5,0])  # a full vessel takes no more
	c.pour(1,2)
	assert(c.level == [3,2,3])
	press(KEY_R)
	assert(c.level == [8,0,0])
	c.level = [4,1,3]
	c.pour(2,1)
	wait(3.)
	assert(c.solved and not c.open)
	# A safe room after the chase: he can save, and the vessels stay as they are.
	game.save_path = "user://test_floors.json"
	game.x = 1860.
	press(KEY_S)
	assert(game.run_saved and game.load_game() and c.solved and c.level == [4,4,0] and game.phase == game.CRYO)
	game.x = game.layout.width-150.
	press(KEY_E)
	assert(game.phase == game.LIFT)

func check_deck():
	assert(game.deck.open and not game.recording)
	for wrong in [[2,1,2],[2,0,0],[1,5,9],[2,3,0]]:
		game.deck.digits = [0]+wrong
		press(KEY_E)
		assert(game.deck.open and not game.deck.cued)
	game.deck.slot = 0
	for key in [KEY_0,KEY_2,KEY_0,KEY_5,KEY_E]: press(key)
	assert(game.deck.cued and not game.deck.open)

func check_chamber():
	var c = game.chamber
	game.reset()
	game.intro = null
	enter(game.CHAMBER,290.)
	# The pit stops him from both sides, and only after the blast.
	wait(9.,1)
	assert(game.phase != game.CHAMBER or game.x <= c.GAP[0])
	game.scare.stop()
	enter(game.CHAMBER,832.)
	press(KEY_E)
	wait(1.5)
	assert(c.past and not game.lower.present)
	wait(9.,1)
	assert(game.x == c.SHUTTER)
	assert(game.phase == game.CHAMBER)
	game.x = 2202.
	press(KEY_E)
	assert(not c.tuned)
	c.holding = 7
	press(KEY_E)
	assert(c.burnt == [7] and c.holding == 0 and not c.tuned)
	c.holding = 5
	press(KEY_E)
	press(KEY_E)
	assert(c.tuned)
	wait(1.5)
	assert(not c.past and game.lower.present and game.phase == game.CHAMBER)
	wait(6.,-1)
	assert(game.phase == game.CAUGHT or game.x >= c.GAP[1])
	# Standing still beside the first lamp, he is not felt. Running, he is.
	enter(game.CHAMBER,832.)
	wait(20.)
	assert(game.phase == game.CHAMBER)
	enter(game.CHAMBER,832.)
	for i in 1500:
		if game.phase == game.CAUGHT: break
		game.advance(1 if i%240 < 120 else -1,1./60.)
	assert(game.phase == game.CAUGHT and game.again())
	game.scare.stop()
	press(KEY_E)
	assert(game.phase == game.CHAMBER and not c.past and not c.tuned)

func check_echo():
	var e = game.echo
	game.reset()
	game.intro = null
	game.character = 1
	game.ending.taken = true
	game.set_room(game.ECHO,290.)
	# A man who stands still is not followed, and no gate opens by itself.
	wait(15.)
	assert(e.trail.is_empty() and e.up == [0.,0.])
	wait(5.,1)
	assert(game.x == e.GATES[0]-48. and e.up[0] < .75)
	# Waiting at the gate, he is caught up by himself.
	wait(9.)
	assert(e.trail.is_empty() and game.x == e.STARTS[0] and game.phase == game.ECHO)
	# One man alone cannot hold the second gate.
	game.x = 1240.
	e.through[0] = true
	wait(1.)
	assert(e.pressed(game,1) and not e.pressed(game,2) and e.up[1] == 0.)
	wait(2.1,1)
	wait(2.)
	assert(game.x > 1660. and e.up[1] == 0.)
	wait(2.)
	assert(e.up[1] == 1.)
	wait(4.,1)
	assert(game.at_end())
	press(KEY_E)
	assert(game.phase == game.ESCAPE)

func check_name():
	## Barsbold's promise, once.
	game.set_room(game.CANTEEN,9999)
	assert(game.encounter.visible and not game.upper.named)
	game.papers.seen.erase("tea")
	game.encounter.center = game.x-300.
	assert(not game.upper.can_call(game))
	game.papers.seen["tea"] = true
	game.encounter.mode = game.encounter.CHASE
	press(KEY_E)
	assert(game.upper.named and game.upper.calm > 5.)
	var stood: float = game.encounter.center
	wait(5.)
	assert(game.phase == game.CANTEEN and game.encounter.center == stood)
	wait(1.5)
	assert(game.upper.calm == 0. and not game.upper.can_call(game))

func check_photo_kept():
	game.reset()
	game.intro = null
	assert(not game.photo.solved and game.photo.placed.size() == 2)
	enter(game.HOLDING,560.)
	game.papers.seen["letter"] = true
	solve()
	assert(game.photo.solved)
	# Dead without a save: everything starts over except the photograph.
	game.catch_player()
	game.scare.stop()
	press(KEY_E)
	assert(game.character == 2 and game.phase == game.EXIT and game.photo.solved)
	game.intro = null
	enter(game.HOLDING,560.)
	press(KEY_E)
	assert(game.photo.playing and game.papers.open == "")
	press(KEY_ESCAPE)
	assert(game.lower.present and game.papers.seen.has("letter"))
	var data = JSON.parse_string(JSON.stringify(game.SaveGame.snapshot(game)))
	game.reset()
	assert(not game.photo.solved)
	game.SaveGame.apply(game,data)
	assert(game.photo.solved)
	game.reset()

func check_goal_texts():
	## The bag shows the present goal, and every goal fits its panel there.
	game.intro = null
	assert(game.tasks.now(game)[0] == goal())
	var face: Font = game.prompt.face
	var source := FileAccess.get_file_as_string("res://tasks.gd")
	var line := RegEx.create_from_string('\\["([^"]+)","([^"]+)"')
	var found := line.search_all(source)
	assert(found.size() > 20)
	for one in found:
		assert(face.get_string_size(one.get_string(1),HORIZONTAL_ALIGNMENT_LEFT,-1,24).x <= 450.,one.get_string(1))
		assert(face.get_multiline_string_size(one.get_string(2),HORIZONTAL_ALIGNMENT_LEFT,450,18).y <= 46.,one.get_string(2))
