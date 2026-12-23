extends SceneTree
## Play the complete movie including the handoff. Run with --fixed-fps 30.
func _initialize():
	run.call_deferred()

func press(code:Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event,true)

func run():
	var game = load("res://hall.tscn").instantiate()
	root.add_child(game)
	game.intro = null
	game.set_room(game.LIFT,1200)
	press(KEY_E)
	press(KEY_SPACE)
	assert(not game.lift_scene.visible and game.character == 2 and game.phase == game.LIFT)
	for frame in 700:
		await process_frame
		if "--capture" in OS.get_cmdline_user_args() and frame in [137,438,528,670]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/lift-game-%d.png" % frame)
		if frame == 420: assert(game.character == 2 and game.lift_scene.visible)
		if frame == 528:
			assert(game.character == 1 and game.phase == game.EXIT)
			assert(not game.lift_scene.visible and game.intro.ready_to_rise())
			press(KEY_E)
	assert(not game.intro and game.character == 1)
	print("PASS: complete lift movie, first wakeup and rise")
	quit()
