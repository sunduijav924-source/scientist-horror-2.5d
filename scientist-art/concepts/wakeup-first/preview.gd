extends SceneTree
# From prototype: godot --script ../scientist-art/concepts/wakeup-first/preview.gd
class Study extends "res://hall.gd":
	var poses := []
	var index := 0
	func prepare(folder:String):
		var reel := Image.load_from_file(folder+"stand-v1.png")
		var rise := Image.load_from_file(folder+"rise-v1.png")
		# Source crop, floor contact centre x and sprite scale.
		poses = [
			[Wakeup.SHEET,Wakeup.FIRST,462,.50],
			[ImageTexture.create_from_image(rise),Rect2(42,53,1980,615),459,.15]]
		for entry in [
			[Rect2i(15,250,458,235),466,.604],
			[Rect2i(448,216,414,269),461,.604],
			[Rect2i(869,228,372,258),473,.61],
			[Rect2i(36,785,409,345),498,.61],
			[Rect2i(469,727,346,405),468,.63],
			[Rect2i(881,679,307,453),454,.638]]:
			var part := reel.get_region(entry[0])
			# Clear the adjacent head and boot where the first two crops intersect.
			if poses.size()==2: part.fill_rect(Rect2i(433,0,25,114),Color.TRANSPARENT)
			if poses.size()==3: part.fill_rect(Rect2i(0,167,30,102),Color.TRANSPARENT)
			poses.append([ImageTexture.create_from_image(part),Rect2(Vector2.ZERO,part.get_size()),entry[1],entry[2]])
		poses.append([WALK,Rect2(0,17,543,687),466,315./687.])
	func _draw():
		var pose = poses[index]
		var region:Rect2 = pose[1]
		var size:Vector2 = region.size*pose[3]
		var floor_point := Vector2(pose[2],707)
		var direction := -1 if index==8 else 1
		var tex:Texture2D = pose[0]
		var uv := region.position/tex.get_size()
		var span := region.size/tex.get_size()
		lighting.set_shader_parameter("poses",tex)
		lighting.set_shader_parameter("feet",floor_point)
		lighting.set_shader_parameter("body_size",size)
		lighting.set_shader_parameter("atlas_rect",Vector4(uv.x,uv.y,span.x,span.y))
		lighting.set_shader_parameter("facing",float(direction))
		lighting.set_shader_parameter("cool_strength",1.)
		draw_monitor(.5)
		draw_team(BACK_ROW)
		draw_set_transform(floor_point-Vector2(0,4),0,Vector2([134,140,126,113,106,103,61,52,41][index],7))
		draw_circle(Vector2.ZERO,1,Color("050610c2"))
		draw_set_transform(floor_point,0,Vector2(direction,1))
		draw_texture_rect_region(tex,Rect2(-size*Vector2(.5,1),size),region,room_tint(floor_point.x))
		draw_set_transform(Vector2.ZERO)
		draw_team(FRONT_ROW)

func _initialize():
	run.call_deferred()

func run():
	var game := Study.new()
	game.prepare(get_script().resource_path.get_base_dir()+"/")
	root.add_child(game)
	game.set_process(false)
	game.door.panel.set_shader_parameter("unlocked",true)
	game.door.panel.set_shader_parameter("opening",1.)
	var camera := Camera2D.new()
	camera.position = Vector2(462,562)
	camera.zoom = Vector2.ONE*1.92
	game.add_child(camera)
	await process_frame
	var export_frames := "--frames" in OS.get_cmdline_user_args()
	for i in 9:
		game.index=i
		game.queue_redraw()
		await RenderingServer.frame_post_draw
		if export_frames:
			root.get_texture().get_image().save_png("/tmp/n1/%d.png"%i)
		else:
			await create_timer([.6,.65,.26,.24,.38,.4,.28,.36,.85][i]).timeout
	quit()
