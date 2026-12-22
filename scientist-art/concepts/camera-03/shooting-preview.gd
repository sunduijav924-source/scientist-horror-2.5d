extends SceneTree
# Independent storyboard. Run with --path prototype --resolution 1320x600.
class Take extends "res://camera/security_camera.gd":
	var gun:Texture2D
	var fall:Texture2D
	var shot := 0
	const ORDER = [4,1,2,3,0]
	const CUT = [0,424,841,1250,1690,2118]
	const FEET = [183,638,1067,1448,1883]
	func staff(i:int):
		var beat := ORDER.find(i)+1
		if shot > beat:
			_team(i,6.)
		elif shot == beat:
			var c:int = Hall.TEAM_MEMBERS[i][3]
			var pos := Vector2(STAFF_X[i],Hall.TEAM_MEMBERS[i][1].y)
			var region := Rect2(CUT[c],0,CUT[c+1]-CUT[c],742)
			var scale_factor:float = [.418,.398,.42,.395,.426][c]
			_cel(fall,region,Vector2(FEET[c],737),pos,Vector2.ONE*scale_factor,1.25)
		else:
			_team(i,0. if shot==0 else 3.87+i*.062)
	func armed(c:int,side:int):
		var pivot := Vector2([242,783,1324,1866][c],705)
		var loc := Vector2(868,742)
		_cel(gun,Rect2(c*543,0,543,724),pivot,loc,Vector2(side,1)*.468,1.32)
		if shot in [1,2,3,4,5]:
			var muzzle := Vector2(505,132) if c==0 else Vector2(999,79)
			var at := loc+(muzzle-pivot)*Vector2(side,1)*.468
			_glow(at,165,Color("ffedd2"),.69)
			draw_set_transform(at,-.29*side if c==1 else 0.,Vector2(side,1))
			draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(30,-11),
				Vector2(22,-4),Vector2(62,2),Vector2(23,4),Vector2(31,15),Vector2(9,5)]),Color("fff6e6"))
			_world()
	func _video():
		_world()
		_glow(Vector2(550,480),348,Color("91b4d5"),.21)
		_glow(Vector2(1194,493),460,Color("ffda98"),.17)
		for i in 3: staff(i)
		if shot==0:
			_actor(STUMBLE,594)
		elif shot <= 5:
			_cel(Hall.WakeupFirst.STAND,Rect2(36,785,409,345),Vector2(240,1130),Vector2(571,734),Vector2(-.55,.55),1.32)
		elif shot == 6:
			_cel(Hall.WakeupFirst.STAND,Rect2(881,679,307,453),Vector2(1034,1132),Vector2(572,738),Vector2(-.63,.63),1.32)
		else:
			_cel(Hall.WALK,Rect2(0,17,543,687),Vector2(271,704),Vector2(570,742),Vector2.ONE*(315./687.),1.38)
		_glass()
		if shot==0: _actor(PUSH,730,-1)
		else: armed([0,0,1,0,0,1,2,3][shot],1 if shot<=3 else -1)
		for i in [3,4]: staff(i)
		draw_set_transform(Vector2.ZERO)
		if shot in [1,2,3,4,5]:
			draw_rect(SCREEN,Color(IVORY,.036))
		draw_circle(Vector2(84,74),9,Color("ff4936"))
		_stamp(111,"КАМЕР   03")
		var f := floori(clock*FPS+.0001)
		_stamp(1556,"02:17:%02d:%02d"%[17+floori(clock),f%24])
func _initialize():
	run.call_deferred()
func run():
	var dir:String=get_script().resource_path.get_base_dir()+"/"
	var game=load("res://camera/security_camera.tscn").instantiate()
	game.background.free()
	game.set_script(Take)
	game.gun=ImageTexture.create_from_image(Image.load_from_file(dir+"actors-gun-v1.png"))
	game.fall=ImageTexture.create_from_image(Image.load_from_file(dir+"colleagues-fall-v1.png"))
	root.add_child(game)
	game.set_process(false)
	var board:=Image.create(1600,1480,false,Image.FORMAT_RGB8)
	board.fill(Color("101217"))
	for i in 8:
		game.shot=i
		game.clock=[1.25,2.1,2.55,3.07,3.89,4.36,5.28,6.17][i]
		game.tape.set_shader_parameter("clock",game.clock)
		game.tape.set_shader_parameter("damage",.04)
		game.tape.set_shader_parameter("exposure",1.)
		game.zoom=1.
		game.shift=Vector2.ZERO
		game.background.position=Vector2.ZERO
		game.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(dir+"take-%02d.png"%(i+1))
		img.resize(792,360,Image.INTERPOLATE_LANCZOS)
		board.blit_rect(img,Rect2i(0,0,792,360),Vector2i(i%2*800+4,floori(i/2.)*370+5))
	board.save_png(dir+"shooting-storyboard-v2.png")
	quit()
