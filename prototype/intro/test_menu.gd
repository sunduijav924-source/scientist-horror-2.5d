extends SceneTree
func _initialize():
	run.call_deferred()

func key(code:Key):
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e,true)

func run():
	var path:String = ProjectSettings.get_setting("application/run/main_scene")
	assert(path == "res://intro/menu.tscn")
	for click in [true,false]:
		change_scene_to_file(path)
		await scene_changed
		var menu = current_scene
		assert(menu.movie.loop and menu.movie.autoplay)
		menu.can_resume = false
		key(KEY_DOWN)
		assert(menu.selected == 2)
		key(KEY_ENTER)
		key(KEY_DOWN)
		key(KEY_ENTER)
		assert(menu.movie.paused)
		key(KEY_ESCAPE)
		key(KEY_UP)
		assert(menu.selected == 0)
		if click:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = true
			e.position = menu.get_global_transform_with_canvas()*Vector2(1210,380)
			root.push_input(e,true)
		else:
			key(KEY_ENTER)
		await scene_changed
		var game = current_scene
		game.set_process(false)
		assert(game.phase == game.EXIT and game.character == 2 and game.intro and not game.intro.rising)
		assert(game.intro.light_time < game.intro.REVEAL)
		game.advance(0,3.)
		assert(game.intro.ready_to_rise())
		key(KEY_E)
		assert(game.intro.rising)
		game.advance(0,5.)
		assert(not game.intro)
	print("PASS: animated main scene, disabled Continue, settings, click and keyboard New Game, wake and rise")
	quit()
