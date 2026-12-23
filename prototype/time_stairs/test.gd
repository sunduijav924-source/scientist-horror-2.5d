extends SceneTree

func _initialize():
	run.call_deferred()

func press(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	root.push_input(event,true)

func run():
	var game = load("res://hall.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.intro = null
	var path = game.time_stairs
	# №2's first walk through the stairwell no longer offers it.
	game.character = 2
	game.set_room(game.STAIRS,1050)
	press(KEY_E)
	assert(not path.visible and game.phase == game.STAIRS)
	# №1 picks up the pistol, and the older man is already on his way.
	game.begin_first()
	game.intro = null
	game.gun_state = game.Gun.ON_FLOOR
	game.x = game.PISTOL_POS.x
	press(KEY_E)
	assert(path.visible and game.gun_state == game.Gun.COLLECTED and game.character == 1)
	press(KEY_A)
	press(KEY_G)
	press(KEY_M)
	assert(path.visible and path.stop == 0 and not game.map.visible and not game.drawing_gun())
	for landing in [0,1]:
		press(KEY_D)
		assert(path.walking == 0.)
		press(KEY_T)
		press(KEY_D)
		game.advance(0,1.1)
		assert(path.stop == landing+1)
	press(KEY_T)
	assert(not path.past)
	press(KEY_ESCAPE)
	game.advance(0,5.)
	assert(game.pause.visible and path.clock == 0.)
	press(KEY_ESCAPE)
	for beat in 5:
		game.advance(0,2.8)
		assert(path.past == (beat%2 == 1))
		if not path.past:
			press(KEY_D)
			assert(path.walking == 0.)
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/landing%d.png"%beat)
		game.advance(0,1.2)
	# Too long on the landing: he is reached, and climbs again from the bottom.
	assert(game.scare.active() and path.visible and path.stop == 0 and path.clock == 0. and not path.past)
	press(KEY_T)
	assert(not path.past)
	game.advance(0,3.)
	game.advance(0,.1)
	assert(not game.scare.active() and game.phase == game.EXIT)
	for landing in 2:
		press(KEY_T)
		press(KEY_D)
		game.advance(0,1.1)
	assert(path.stop == 2)
	game.advance(0,7.9)
	press(KEY_D)
	game.advance(0,.5)
	assert(path.past and path.clock == 7.9)
	game.advance(0,.6)
	assert(path.stop == 3 and path.clock == 0.)
	press(KEY_E)
	assert(path.visible)
	press(KEY_T)
	press(KEY_E)
	assert(not path.visible and game.phase == game.EXIT and game.character == 1 and game.can_draw())
	press(KEY_G)
	assert(game.drawing_gun())
	# Loading or starting over in the middle of it returns to №1, not to №2.
	game.begin_first()
	game.intro = null
	path.open()
	press(KEY_ESCAPE)
	press(KEY_L)
	assert(not path.visible and game.character == 1 and game.intro)
	game.queue_free()
	await create_timer(.1).timeout
	print("PASS: time stairs after the pistol, four shifts, pause, caught, locked crossing, back to the hall")
	quit()
