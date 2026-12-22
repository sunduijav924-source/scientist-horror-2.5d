extends SceneTree
# godot --path prototype --script ../scientist-art/concepts/control-room/watch.gd
class Room extends Node2D:
	var plate:Texture2D
	var feed:Texture2D
	func _draw():
		draw_set_transform(Vector2.ZERO,0,Vector2(1860./1877.,846./838.))
		draw_texture(plate,Vector2.ZERO)
		var screen := PackedVector2Array([Vector2(889,451),Vector2(916,446),Vector2(1005,446),Vector2(1029,452),Vector2(1036,478),Vector2(1034,540),Vector2(1026,553),Vector2(998,557),Vector2(912,557),Vector2(889,552),Vector2(883,535),Vector2(883,472)])
		var uv := PackedVector2Array()
		for p in screen: uv.append((p-Vector2(838,445))/Vector2(247,114))
		draw_polygon(screen,PackedColorArray([Color(.87,1.,1.,.87)]),uv,feed)
		for y in range(454,551,3):
			draw_line(Vector2(889,y),Vector2(1030,y),Color("07121f46"))
		draw_set_transform(Vector2(591,719),0,Vector2(1,.09))
		draw_circle(Vector2.ZERO,90,Color("03050ac7"))
		draw_set_transform(Vector2(632,720))
		draw_texture_rect_region(preload("res://walk.png"),Rect2(-124.5,-315,249,315),Rect2(0,17,543,687),Color(.93,1.04,1.14))

func _initialize():
	run.call_deferred()

func run():
	var dir:String = get_script().resource_path.get_base_dir()+"/"
	var room := Room.new()
	room.plate=ImageTexture.create_from_image(Image.load_from_file(dir+"control-room-v1.png"))
	room.feed=ImageTexture.create_from_image(Image.load_from_file(dir+"../camera-03/push.png"))
	root.add_child(room)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir+"watch-v1.png")
	quit()
