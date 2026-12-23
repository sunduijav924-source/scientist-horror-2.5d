extends SceneTree
## Random keys in every room, looking for a crash or a state he cannot walk out of
## (Claude, 2026-12-24). `-- 7` picks another seed.
const KEYS := [KEY_E,KEY_E,KEY_E,KEY_E,KEY_S,KEY_G,KEY_R,KEY_TAB,KEY_M,KEY_N,KEY_F,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SPACE,KEY_ESCAPE,KEY_ESCAPE]
var game

func _initialize(): run.call_deferred()

func press(code: Key):
	var event := InputEventKey.new()
	event.pressed = true
	event.physical_keycode = code
	root.push_input(event,true)

func free_to_walk() -> bool:
	## Let go of everything, the way a person would, and see whether he moves.
	for tries in 40:
		if game.phase in [game.END,game.FINALE] or game.lift_scene.visible: return true
		if game.hiding: press(KEY_S)
		if game.phase == game.CAUGHT: press(KEY_E)
		if game.pause.visible: press(KEY_ESCAPE)
		var from: float = game.x
		var room: int = game.phase
		for i in 60: game.advance(1 if tries%2 == 0 else -1,1./60.)
		if absf(game.x-from) > 20. or game.phase != room: return true
		if tries%3 == 2: press(KEY_ESCAPE)
		elif tries%7 == 6: press(KEY_E)
	return false

func run():
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() else 1
	game = load("res://hall.tscn").instantiate()
	game.save_path = "user://monkey%d.json" % first
	game.recall.quick = true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var bad := 0
	var runs := 0
	for turn in 3:
		for who in [2,1]:
			var rooms: Array = [game.STAIRS,game.WARD,game.WORKSHOP,game.HOLDING,game.MORGUE,game.CHAMBER,game.VENT,game.CRYO,game.LIFT] if who == 2 else [game.EXIT,game.STAIRS,game.WARD,game.WORKSHOP,game.POWER,game.REST,game.CANTEEN,game.CHRONO,game.ARCHIVE,game.OFFICE,game.CONTROL,game.ECHO,game.ESCAPE]
			for room in rooms:
				DirAccess.remove_absolute(game.save_path)
				game.reset()
				game.intro = null
				game.character = who
				seed(first*1000+turn*100+room*2+who)
				game.set_room(room,randf_range(200.,game.layout.width-200. if game.layout.width > 500. else 1500.))
				var log := []
				var dir := 0
				for i in 60*35:
					if i%20 == 0:
						dir = [-1,0,1,1][randi()%4]
						game.running = randf() < .3
						if randf() < .7:
							var key: Key = KEYS[randi()%KEYS.size()]
							log.append(OS.get_keycode_string(key))
							press(key)
					game.advance(dir,1./60.)
				game.running = false
				runs += 1
				if not free_to_walk():
					bad += 1
					print("STUCK №%d from room %d, now %d x %.0f, last keys %s" % [who,room,game.phase,game.x,log.slice(-9)])
	print("PASS" if bad == 0 else "FAIL",": ",runs," random runs, ",bad," stuck")
	DirAccess.remove_absolute(game.save_path)
	quit(1 if bad else 0)
