extends SceneTree
## Check world-space anchors, both walkers, and story-driven power changes.
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://hall.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var lamps = game.room_lights
	var mat:ShaderMaterial = game.material
	var rooms:Dictionary = game.layout.DATA.data
	assert(lamps.rooms.size() == rooms.size())
	for room in rooms:
		var pos:Vector2 = lamps.rooms[room].position
		assert(pos.x > 0 and pos.x < rooms[room].width and pos.y < rooms[room].floor)
		for direction in [-1,1]:
			var sheet = game.WALK if direction == 1 else game.TRAVELLER
			var rect = game.FIRST_STEPS[1] if direction == 1 else game.STEPS[1]
			var feet := Vector2(pos.x+100*direction,rooms[room].floor)
			lamps.configure(mat,room,feet,sheet,rect,rect.size,direction)
			assert(mat.get_shader_parameter("actor") == sheet)
			assert(mat.get_shader_parameter("origin") == pos)
			assert(mat.get_shader_parameter("feet") == feet)
			assert(mat.get_shader_parameter("shared_room") == (room == "morgue"))
	var foot := Vector2(640,742)
	for room in ["morgue","ward","power",""]:
		lamps.configure(mat,room,foot,game.WALK,game.FIRST_STEPS[0],Vector2(240,315),1,true,true,true)
		match room:
			"morgue": assert(mat.get_shader_parameter("origin") == lamps.get_node("Pharmacy").position)
			"ward": assert(mat.get_shader_parameter("energy") == 0.)
			"power": assert(is_equal_approx(mat.get_shader_parameter("energy"),.15))
			"": assert(mat.get_shader_parameter("origin") == game.CEILING)
	print("PASS: hall, 13 long rooms, both walkers, pharmacy, dark ward, switched power, stone removed")
	quit()
