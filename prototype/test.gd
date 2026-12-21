extends SceneTree

func _initialize():
	run.call_deferred()

func press(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	root.push_input(event, true)

func mouse(at: Vector2, pressed: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)

func move_mouse(at: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event,true)

func swipe(from: Vector2, distance: float):
	mouse(from,true)
	move_mouse(from + Vector2.DOWN * distance)
	mouse(from + Vector2.DOWN * distance,false)

func wake(game):
	game.advance(0,3)
	assert(game.intro.ready_to_rise())
	press(KEY_E)
	game.advance(0,5)
	assert(not game.intro)

func run():
	var game = load("res://hall.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var regions := []
	for member in game.BACK_ROW + game.FRONT_ROW:
		assert(Rect2(Vector2.ZERO, game.TEAM.get_size()).encloses(member[0]))
		for region in regions:
			assert(not member[0].intersects(region))
		regions.append(member[0])
	assert(regions.size() == 5)
	# The flask sits on the left desk at game scale and matches the newest Krita file.
	var flask: Rect2 = game.flask_rect()
	assert(is_equal_approx(flask.size.y, game.FLASK_HEIGHT))
	assert(flask.position.x > 300 and flask.end.x < 480 and flask.end.y > game.FLASK_BASE.y)
	var art := ProjectSettings.globalize_path("res://").path_join("../scientist-art/concepts/glass-flask")
	var kras := Array(DirAccess.get_files_at(art)).filter(
		func(f): return f.begins_with("flask-v") and f.ends_with(".kra"))
	kras.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
	var zip := ZIPReader.new()
	assert(zip.open(art.path_join(kras.back())) == OK)
	assert(zip.read_file("mergedimage.png") == FileAccess.get_file_as_bytes("res://flask.png"))
	zip.close()
	assert(game.light_strength(game.MACHINE_LIGHT.x, game.MACHINE_LIGHT, game.LIGHT_RADIUS) == 1.0)
	assert(game.light_strength(game.MACHINE_LIGHT.x - 200, game.MACHINE_LIGHT, game.LIGHT_RADIUS) == game.light_strength(game.MACHINE_LIGHT.x + 200, game.MACHINE_LIGHT, game.LIGHT_RADIUS))
	assert(game.light_strength(game.MACHINE_LIGHT.x, game.CEILING, 630) == 0.0)
	assert(game.intro.darkness() == 1)
	game.interact()
	press(KEY_E)
	press(KEY_SPACE)
	game.advance(-1,3)
	assert(game.x == game.START_X and game.phase == game.EXIT and game.intro.ready_to_rise())
	assert(game.intro.darkness() == 0)
	press(KEY_E)
	game.advance(1,.7)
	assert(game.intro.pose() == game.intro.POSES[2])
	press(KEY_R)
	assert(not game.intro.rising and game.intro.light_time == 0)
	game.advance(0,3)
	press(KEY_E)
	# Right hand moves from the lapel to the reading pose and back.
	game.advance(1,1.95)
	assert(game.intro.pose() == game.intro.POSES[5])
	game.advance(1,.2)
	assert(game.intro.pose() == game.intro.POSES[6])
	game.advance(1,.55)
	press(KEY_E)
	assert(game.intro.pose() == game.intro.POSES[7])
	assert(game.x == game.START_X and not game.badge.visible)
	game.advance(1,1.23)
	assert(game.intro.pose() == game.intro.POSES[6])
	game.advance(1,.13)
	assert(game.intro.pose() == game.intro.POSES[5])
	game.advance(1,.15)
	assert(not game.intro and game.x == game.START_X)
	game.advance(-1,10)
	assert(game.x == 125)
	game.advance(1,10)
	assert(game.x == 1735)
	game.reset()
	wake(game)
	await process_frame
	var badge = game.badge
	var door = game.door
	var prompt = game.prompt
	var impacts := []
	game.glass.shattered.connect(func(at): impacts.append(at))
	for direction in [-1,1]:
		game.x = game.FLASK_BASE.x
		game.facing = direction
		assert(game.near_flask())
		press(KEY_E)
		assert(not badge.visible and game.glass.state == game.Glass.HELD)
		press(KEY_G)
		game.advance(0,.25)
		assert(game.glass.state == game.Glass.FLIGHT)
		assert(game.glass.position_at(game.glass.time).y < game.glass.origin.y)
		game.advance(0,1)
		press(KEY_G)
		game.advance(0,1)
		assert(game.glass.state == game.Glass.BROKEN)
		assert((impacts.back().x-game.x)*direction > 0)
		assert(impacts.back().y == game.FLOOR_Y if direction == 1 else impacts.back().x == game.Glass.RADIUS)
		game.reset()
		wake(game)
	assert(impacts.size() == 2)
	for sample in [[1150,"Үзэх"],[1300,""],[1460,"Унших"],[1512,"Унших"],[1590,"Үзэх"],[1735,"Ашиглах"],[1010,""]]:
		game.x = sample[0]
		var chest := Vector2(game.x,game.FLOOR_Y-209)
		game.draw_interaction(chest)
		if sample[1].is_empty():
			assert(not prompt.visible)
		else:
			assert(prompt.visible and prompt.position == chest)
			assert(prompt.key == "E" and prompt.verb == sample[1])
			if game.x == 1735:
				assert(prompt.left < 0)
	# Reading takes priority where the wall, last badge and reader overlap.
	game.x = game.NOTE_POSITION.x
	assert(door.in_range(game.x) and game.nearby_badge() == 4)
	for i in 2:
		press(KEY_E)
		assert(game.note.visible and not prompt.visible)
		for key in [KEY_E,KEY_SPACE,KEY_I,KEY_R,KEY_C]:
			press(key)
		game.advance(-1,2)
		assert(game.note.visible and game.x == game.NOTE_POSITION.x)
		assert(not badge.visible and not game.recording and game.phase == game.EXIT)
		assert(door.state == door.LOCKED and door.feedback == 0)
		press(KEY_ESCAPE)
		assert(not game.note.visible)
	game.advance(-1,1)
	assert(not game.near_note() and not game.note.visible)
	press(KEY_C)
	assert(not game.recording)
	game.x = 274
	press(KEY_C)
	assert(not game.recording)
	game.preview_camera = true
	press(KEY_E)
	assert(badge.visible)
	press(KEY_C)
	assert(not game.recording)
	press(KEY_ESCAPE)
	press(KEY_C)
	var camera = game.recording
	assert(camera and camera.embedded and camera.playing)
	press(KEY_SPACE)
	assert(not camera.playing)
	camera.seek(3.0)
	press(KEY_LEFT)
	assert(is_equal_approx(camera.clock,71.0/24.0))
	press(KEY_E)
	game.advance(1,1)
	assert(not badge.visible and game.x == 274 and game.phase == game.EXIT)
	press(KEY_R)
	assert(camera.playing and camera.clock == 0 and game.x == 274)
	press(KEY_ESCAPE)
	assert(not game.recording and game.x == 274)
	await process_frame
	game.x = 610
	press(KEY_I)
	assert(not badge.visible)
	game.x = 1590
	press(KEY_SPACE)
	assert(door.state == door.LOCKED and not badge.visible and door.feedback > 0)
	game.scan_badge(2)
	assert(door.state == door.LOCKED)
	game.advance(0,3)
	assert(door.message.is_empty())
	game.x = 1150
	assert(not game.nearby())
	press(KEY_E)
	assert(badge.visible and badge.current == 2)
	game.advance(1,1)
	press(KEY_R)
	assert(game.x == 1150 and badge.visible)
	mouse(Vector2(930,374), true)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(100,50)
	drag.position = Vector2(1030,424)
	root.push_input(drag,true)
	mouse(drag.position,false)
	assert(badge.angles.x > 0 and badge.angles.y < 0 and not badge.dragging)
	press(KEY_SPACE)
	await create_timer(0.55).timeout
	assert(cos(badge.angles.x) < -0.99 and is_zero_approx(badge.angles.y))
	assert(game.phase == game.EXIT)
	press(KEY_ESCAPE)
	assert(not badge.visible and game.nearby_badge() == 2)
	for index in [0,3,1,2,4]:
		game.x = [183,706,1150,449,1590][index]
		if index == 3:
			press(KEY_E)
			assert(game.glass.state == game.Glass.HELD)
		press(KEY_E)
		assert(badge.visible and badge.current == index and badge.angles == Vector2.ZERO)
		assert(badge.material_3d.get_shader_parameter("sheet") == badge.CARDS[index])
		if index == 0:
			mouse(badge.take.get_rect().get_center(),true)
			mouse(badge.take.get_rect().get_center(),false)
		else:
			press(KEY_F)
		assert(not badge.visible and game.nearby_badge() == -1)
	assert(badge.collected == [0,3,1,2,4])
	game.x = 610
	game.scan_badge(2)
	assert(door.state == door.LOCKED)
	press(KEY_I)
	assert(badge.visible and badge.current == 0)
	press(KEY_F)
	assert(badge.visible and badge.collected.size() == 5)
	for index in [3,1,2,4,0]:
		press(KEY_TAB)
		assert(badge.current == index)
	press(KEY_I)
	assert(not badge.visible)
	game.x = 1590
	var reader = badge.reader
	var start: Vector2 = reader.START.get_center()
	press(KEY_SPACE)
	assert(reader.visible and badge.current == 0)
	press(KEY_F)
	press(KEY_SPACE)
	swipe(start,0)
	swipe(start - Vector2(300,0),reader.TRAVEL)
	swipe(start,-100)
	assert(not reader.denied and door.feedback == 0 and reader.offset == 0)
	mouse(start,true)
	move_mouse(start + Vector2(0,150))
	press(KEY_TAB)
	assert(badge.current == 0 and reader.dragging and reader.offset == 150)
	mouse(start + Vector2(0,150),false)
	await create_timer(0.25).timeout
	assert(reader.offset == 0 and not reader.dragging and door.feedback == 0)
	press(KEY_ESCAPE)
	assert(not badge.visible and door.state == door.LOCKED)
	for n in [0,1,2,4]:
		press(KEY_SPACE)
		assert(badge.visible and reader.visible)
		for i in n:
			press(KEY_TAB)
		assert(badge.current != 2)
		swipe(start,reader.TRAVEL + 10)
		assert(door.feedback > 0 and reader.denied and badge.collected.size() == 5)
		assert(door.state == door.LOCKED and door.progress == 0)
		assert(not door.panel.get_shader_parameter("unlocked"))
		press(KEY_ESCAPE)
	press(KEY_SPACE)
	for i in 3:
		mouse(badge.next.get_rect().get_center(),true)
		mouse(badge.next.get_rect().get_center(),false)
	assert(badge.current == 2 and reader.visible)
	swipe(start,reader.TRAVEL - 10)
	assert(door.state == door.LOCKED)
	await create_timer(0.25).timeout
	swipe(start,reader.TRAVEL)
	assert(reader.granted and door.state == door.APPROACH)
	press(KEY_TAB)
	assert(badge.current == 2)
	await create_timer(0.65).timeout
	assert(not badge.visible)
	game.advance(0,absf(game.x - door.STAND_X)/game.SPEED + 0.01)
	assert(door.state == door.OPENING and door.panel.get_shader_parameter("unlocked"))
	press(KEY_E)
	assert(not game.note.visible)
	press(KEY_I)
	game.advance(1,0.2)
	assert(not badge.visible and door.progress == 0 and game.x == door.STAND_X and game.frame == 0)
	game.advance(0,0.8)
	assert(door.progress > 0 and door.progress < 1)
	game.advance(0,1)
	assert(door.state == door.OPEN and door.progress == 1 and game.phase == game.EXIT)
	assert(badge.collected.size() == 5)
	# No other objective: the open door is the way out.
	game.x = game.EXIT_X - 1
	press(KEY_SPACE)
	assert(game.phase == game.EXIT and game.hint > 0)
	game.x = game.EXIT_X
	press(KEY_E)
	assert(game.phase == game.STAIRS)
	press(KEY_R)
	assert(badge.collected.is_empty())
	assert(door.state == door.LOCKED and not door.panel.get_shader_parameter("unlocked"))
	wake(game)
	# The old stone, meter and machine spots no longer advance anything.
	for spot in [1278,355,1194]:
		game.x = spot
		press(KEY_SPACE)
		assert(game.phase == game.EXIT and game.hint > 0)
	game.x = 1700
	press(KEY_SPACE)
	assert(game.phase == game.EXIT and door.state == door.LOCKED and door.feedback > 0)
	game.advance(0,3)
	game.x = 1150
	press(KEY_E)
	press(KEY_F)
	game.x = 1650
	press(KEY_E)
	assert(badge.current == 2 and reader.visible and not badge.next.visible)
	press(KEY_F)
	assert(door.state == door.LOCKED)
	swipe(start,reader.TRAVEL)
	await create_timer(0.65).timeout
	game.advance(0,1)
	game.advance(0,2)
	assert(door.state == door.OPEN and game.phase == game.EXIT)
	game.x = game.NOTE_POSITION.x
	press(KEY_E)
	assert(game.note.visible and door.state == door.OPEN)
	press(KEY_ESCAPE)
	game.x = 250
	press(KEY_C)
	assert(game.recording)
	game.recording._process(6.81)
	assert(not game.recording and game.x == 250 and game.phase == game.EXIT)
	assert(door.state == door.OPEN and badge.collected == [2])
	# Save at the hall's old monitor. Away from it, S does nothing.
	game.save_path = "user://test_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.save_exists = false
	game.x = 600
	press(KEY_S)
	assert(not game.save_exists)
	game.x = game.TERMINALS[game.EXIT]
	press(KEY_S)
	assert(game.save_exists and game.saved_flash > 0)
	var saved: Dictionary = game.SaveGame.read(game.save_path)
	assert(int(saved.character) == 2 and int(saved.room) == game.EXIT and saved.door_open)
	game.x = 1700
	press(KEY_SPACE)
	assert(game.phase == game.STAIRS)
	press(KEY_E)
	assert(game.phase == game.EXIT and badge.collected == [2] and door.state == door.OPEN)
	press(KEY_E)
	game.advance(1,5)
	press(KEY_E)
	assert(game.phase == game.WARD)
	for i in 360: game.advance(0,1./60.)
	assert(game.encounter.mode == game.encounter.PATROL)
	for i in 300: game.advance(1,1./60.)
	assert(game.phase == game.CAUGHT)
	# Caught: back to the last save, not the ward door.
	press(KEY_E)
	assert(game.phase == game.EXIT and game.x == game.TERMINALS[game.EXIT] and not game.intro)
	assert(door.state == door.OPEN and badge.collected == [2])
	game.x = 1700
	press(KEY_E)
	game.x = 1600
	press(KEY_E)
	assert(game.phase == game.WARD and badge.collected == [2])
	press(KEY_E)
	press(KEY_S)
	press(KEY_G)
	for i in 30: game.advance(1,1./60.)
	assert(game.hiding and game.encounter.mode == game.encounter.ALERT)
	assert(game.glass.impact.x == game.Glass.RADIUS)
	for i in 216: game.advance(1,1./60.)
	assert(game.phase == game.WARD and game.encounter.mode == game.encounter.SEARCH)
	assert(game.encounter.center < game.x)
	press(KEY_S)
	for i in 370: game.advance(1,1./60.)
	press(KEY_E)
	# Workshop: charge the phone, read a note, then the barred door ends №2's part.
	var phone = game.phone
	assert(game.phase == game.WORKSHOP and game.x == 245 and not game.encounter.visible)
	game.x = 1700
	press(KEY_E)
	assert(game.phase == game.WORKSHOP)
	game.x = game.CHARGER_X
	press(KEY_E)
	assert(game.charging and not game.charged())
	game.advance(1,1)
	assert(game.x == game.CHARGER_X and not phone.visible)
	game.advance(0,game.CHARGE_TIME)
	assert(game.charged() and not game.charging and phone.visible and phone.reading == -1)
	press(KEY_DOWN)
	press(KEY_DOWN)
	press(KEY_E)
	assert(phone.reading == 2 and phone.read == [2])
	game.advance(1,1)
	assert(game.x == game.CHARGER_X)
	press(KEY_ESCAPE)
	assert(phone.visible and phone.reading == -1)
	press(KEY_UP)
	press(KEY_UP)
	press(KEY_UP)
	assert(phone.selected == 2)
	press(KEY_ESCAPE)
	assert(not phone.visible and game.phase == game.WORKSHOP)
	press(KEY_E)
	assert(phone.visible and phone.selected == 0)
	press(KEY_ESCAPE)
	press(KEY_R)
	assert(game.phase == game.WORKSHOP and game.x == 245 and phone.read.is_empty() and not game.charged())
	game.x = game.CHARGER_X
	press(KEY_SPACE)
	game.advance(0,game.CHARGE_TIME)
	press(KEY_E)
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	assert(phone.read == [0] and not phone.visible)
	game.x = game.TERMINALS[game.WORKSHOP]
	press(KEY_S)
	saved = game.SaveGame.read(game.save_path)
	assert(int(saved.room) == game.WORKSHOP and saved.phone_read == [0.] and saved.charge_time == game.CHARGE_TIME)
	game.x = 1700
	press(KEY_E)
	# №1 wakes in the hall. №2's open door stays open, the badges №2 took are gone.
	assert(game.character == 1 and game.phase == game.EXIT and game.intro.get_script() == game.WakeupFirst)
	assert(door.state == door.OPEN and game.taken_by_second.has(2) and badge.collected.is_empty())
	assert(not game.intro.phone_check and game.x == game.WakeupFirst.LIE.x)
	press(KEY_E)
	assert(not game.intro.rising)
	game.advance(0,3)
	assert(game.intro.ready_to_rise())
	press(KEY_E)
	var poses := {}
	while game.intro:
		poses[game.intro.pose()[1]] = true
		game.advance(1,1./30.)
	assert(poses.size() == 9 and game.x == game.WakeupFirst.LIE.x and game.facing == -1)
	assert(is_equal_approx(game.depth,game.WakeupFirst.LIE.y-game.FLOOR_Y))
	game.advance(1,1)
	assert(game.x > game.WakeupFirst.LIE.x and game.depth == 0 and game.facing == 1)
	assert(game.FIRST_STEPS.has(game.FIRST_STEPS[game.frame]) and game.frame in [1,2,3])
	await process_frame
	game.x = 1150
	assert(game.nearby_badge() == -1)
	assert(not game.near_flask())
	game.x = 706
	assert(game.nearby_badge() == 1)
	press(KEY_E)
	press(KEY_F)
	assert(badge.collected == [1])
	game.x = 1700
	press(KEY_E)
	assert(game.phase == game.STAIRS)
	game.x = 1650
	press(KEY_E)
	assert(game.phase == game.STAIRS)
	press(KEY_R)
	assert(game.character == 1 and game.phase == game.EXIT and game.intro and badge.collected.is_empty())
	assert(game.taken_by_second == [2] and door.state == door.OPEN)
	game.reset()
	assert(game.x == game.START_X and game.phase == game.EXIT and game.intro)
	assert(not phone.visible and phone.read.is_empty() and not game.charged())
	assert(game.character == 2 and game.taken_by_second.is_empty() and game.intro.get_script() != game.WakeupFirst)
	# Continue from the save while the hall wakes up.
	press(KEY_L)
	assert(not game.intro and game.phase == game.WORKSHOP and game.character == 2)
	assert(phone.read == [0] and game.charged() and badge.collected.has(2) and door.state == door.OPEN)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.save_exists = false
	game.reset()
	press(KEY_L)
	assert(game.intro and game.phase == game.EXIT)
	game.queue_free()
	await create_timer(0.1).timeout
	print("PASS: reveal, wake, phone, paper note, hidden archive, monitor, playback, return, swipe, movement, badges, mouse, reader, rejection, unlock, swing, stairs, patrol, capture, retry, hiding, distraction, ward exit, workshop, charging, phone notes, character switch, first wake, first badges, save, caught load, continue, flask, restart")
	quit()
