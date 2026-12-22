extends SceneTree
# Render with --path prototype --resolution 1860x846 --script ../scientist-art/concepts/camera-03/shooting-motion.gd
class Reel extends "res://camera/security_camera.gd":
	const TIMES = [5.58,3.17,3.89,4.94,2.46]
	const CUT = [0,424,841,1250,1690,2118]
	const FEET = [183,638,1067,1448,1883]
	const RED := Color("841e28")
	var gun:Texture2D
	var fall:Texture2D
	var kick := 0.
	var flash := 0.
	var last := -1
	func pose(t:float):
		clock=t
		last=-1
		for i in 5:
			if t>=TIMES[i] and (last<0 or TIMES[i]>TIMES[last]): last=i
		var age:float=t-TIMES[last] if last>=0 else 20.
		kick=smoothstep(0.,.075,age)*(1.-smoothstep(.08,.31,age))
		flash=1.-smoothstep(0.,.081,age)
		zoom=1.003
		shift=SCREEN.get_center()*(1.-zoom)+Vector2(.42*sin(148*t),.46*sin(110*t))*(1.+kick*1.7)
		background.position=shift
		background.scale=Vector2.ONE*zoom
		tape.set_shader_parameter("clock",t)
		var glitch:=0.
		for cut in [.14,1.65,4.38,6.42,9.3]:
			glitch=maxf(glitch,1.-smoothstep(.01,.105,absf(t-cut)))
		tape.set_shader_parameter("damage",glitch*.8+flash*.13)
		tape.set_shader_parameter("exposure",smoothstep(0.,.31,t)*(1.-smoothstep(9.28,9.72,t)))
		queue_redraw()

	func stain(at:Vector2,r:Vector2,seed_id:int):
		if r.y < 1.: return
		var points:=PackedVector2Array()
		for j in 25:
			points.append(at+Vector2.from_angle(j*TAU/25.)*r*(.8+.22*sin(j*17.3+seed_id)))
		draw_colored_polygon(points,Color("741723ea"))
		for j in 6:
			var p:=at+Vector2.from_angle(j*2.43+seed_id)*r*1.23
			draw_circle(p,1.+j%3,Color("842331b8"))

	func staff(i:int):
		var m:Array=Hall.TEAM_MEMBERS[i]
		var id:int=m[3]
		var dt:float=clock-TIMES[i]
		var dir:=1. if STAFF_X[i]>868 else -1.
		var feet:=Vector2(STAFF_X[i],m[1].y)
		var end:Vector2=m[1]
		if i==1: end.x=1285
		if i==2: end.x=1660
		var chest:=feet+Vector2(0,-204)
		if dt<=0.:
			_team(i,3.87+i*.062 if clock>1.05+i*.13 else 0.)
			return
		var spot:=end+Vector2([ -28,59,39,-48,-59 ][i],1)
		if dt>.48:
			var spread:=smoothstep(.48,1.6,dt)
			stain(spot,Vector2(12+39*spread,2+6*spread),i)
		if dt<.12:
			_team(i,3.87+i*.062)
		elif dt<.56:
			var u:float=(dt-.12)/.44
			var turn:=smoothstep(.15,1.,u)
			var angle:float=[-1.13,.38,-.4,-1.,1.14][i]*turn
			var anchor:=feet.lerp(end,turn*.62)+Vector2(dir*12.*sin(u*PI),0)
			var factor:float=[.418,.398,.42,.395,.426][id]
			var src:=Rect2(CUT[id],0,CUT[id+1]-CUT[id],742)
			var pivot:=Vector2(FEET[id],737)
			# Pivot on the shoe that bears the falling weight.
			var offset:=Vector2([-63.,40.,-76.,-48.,57.][i],0.)
			anchor.x += (offset.x * turn * .45)
			_shadow(anchor,62)
			draw_set_transform(shift+(anchor+offset-offset.rotated(angle))*zoom,angle,Vector2.ONE*factor*zoom)
			draw_texture_rect_region(fall,Rect2(src.position-pivot,src.size),src,Color(1.22,1.22,1.22))
			_world()
			chest=anchor+(Vector2([0.,-17.,9.,14.,-10.][i],-149)-offset).rotated(angle)+offset
		else:
			_team(i,6.)
			chest=end+Vector2([-23,76,-68,-37,-60][i],[-30,-73,-83,-38,-24][i])
		stain(chest,Vector2(10,13)*smoothstep(0.,.19,dt),i)
		if dt>.03 and dt<.32:
			for j in 9:
				var v:=Vector2(dir*(85+13*j),-90.+120.*sin(6.9*j+i))
				var p:=feet+Vector2(dir*28.,-210)+v*dt+Vector2.DOWN*590*dt*dt
				draw_line(p,p+v*.025,Color(RED,1.-smoothstep(.10,.32,dt)),1.7+j%3,true)

	func scientist():
		var stand=Hall.WakeupFirst.STAND
		var t:=clock
		if t<.92 or t>=7.04:
			var x:=657. if t<.92 else 570.
			_cel(Hall.WALK,Rect2(0,17,543,687),Vector2(271,704),Vector2(x,742),Vector2.ONE*(315./687.),1.38)
		elif t<1.47:
			_actor(STUMBLE,657-92*smoothstep(.92,1.46,t))
		elif t<1.61 or t>=6.77:
			_cel(stand,Rect2(881,679,307,453),Vector2(1034,1132),Vector2(572,738),Vector2(-.63,.63),1.32)
		elif t<1.8 or t>=6.55:
			_cel(stand,Rect2(469,727,346,405),Vector2(635,1130),Vector2(575,737),Vector2(-.61,.61),1.32)
		else:
			_cel(stand,Rect2(36,785,409,345),Vector2(240,1130),Vector2(571,734),Vector2(-.55,.55),1.32)

	func traveller():
		var t:=clock
		if t<.8:
			_actor(WAIT,827,-1)
			return
		if t<1.5:
			_actor(PUSH,789-79*smoothstep(.84,1.42,t),-1)
			return
		if t<2.:
			_actor([WAIT,PASSING,STRIDE,PASSING][mini(3,int((t-1.5)*8))],lerpf(710.,868.,smoothstep(1.5,2.,t)))
			return
		var side:=1 if t<4.38 else -1
		var loc:=Vector2(868.-side*4.*kick,742)
		if t<2.16 or (t>4.29 and t<4.5) or t>=8.18:
			_cel(gun,Rect2(1629,0,543,724),Vector2(1866,705),loc,Vector2(side,1)*.468,1.32)
			return
		if t<2.32 or (t>4.17 and t<4.66) or t>7.55:
			_cel(gun,Rect2(1086,0,543,724),Vector2(1324,705),loc,Vector2(side,1)*.468,1.32)
			return
		# The sleeve and weapon rotate about the shoulder behind the foreground coat.
		var scale_xy:=Vector2(side,1)*.468
		var joint:=loc+Vector2(-6,-539)*scale_xy
		var tilt:=(.012*sin(6.*t)-kick*.27+.105*smoothstep(7.,7.55,t))*side
		_shadow(loc,59)
		draw_set_transform(shift+joint*zoom,tilt,scale_xy*zoom)
		draw_texture_rect_region(gun,Rect2(-6,-52,293,114),Rect2(230,114,293,114),Color(1.32,1.32,1.32))
		draw_set_transform(shift+loc*zoom,0,scale_xy*zoom)
		draw_texture_rect_region(gun,Rect2(-104,-705,146,237),Rect2(138,0,146,237),Color(1.32,1.32,1.32))
		draw_texture_rect_region(gun,Rect2(-104,-468,225,487),Rect2(138,237,225,487),Color(1.32,1.32,1.32))
		_world()
		var at:=joint+(Vector2(269,-34)*scale_xy).rotated(tilt)
		if last>=0:
			var age:float=t-TIMES[last]
			if age<.45:
				for j in 4:
					var drift:=Vector2(868+side*(133.+age*(40.+j*23.)),474-age*(48.+j*15.))
					draw_circle(drift,age*(28+j*5),Color(IVORY,.048*(1.-age/.45)))
		if flash>0.:
			_glow(at,174,Color("ffefce"),.75*flash)
			draw_set_transform(shift+at*zoom,tilt,Vector2(side,1)*zoom*flash)
			draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(29,-11),Vector2(22,-4),
				Vector2(58,1),Vector2(20,5),Vector2(32,15),Vector2(10,6)]),Color("fff6e6"))
			_world()

	func _video():
		_world()
		_glow(Vector2(550,480),348,Color("91b4d5"),.21)
		_glow(Vector2(1194,493),460,Color("ffda98"),.17)
		for i in 3: staff(i)
		scientist()
		_glass()
		traveller()
		for i in [3,4]: staff(i)
		draw_set_transform(Vector2.ZERO)
		draw_rect(SCREEN,Color(IVORY,.05*flash))
		if fmod(clock,1.)<.79: draw_circle(Vector2(84,74),9,Color("ff4936"))
		_stamp(111,"КАМЕР   03")
		var f:=roundi(clock*FPS)
		_stamp(1556,"02:17:%02d:%02d"%[17+floori(clock),f%24])

func _initialize():
	run.call_deferred()

func run():
	var dir:String=get_script().resource_path.get_base_dir()+"/"
	var game=load("res://camera/security_camera.tscn").instantiate()
	game.background.free()
	game.set_script(Reel)
	game.gun=ImageTexture.create_from_image(Image.load_from_file(dir+"actors-gun-v1.png"))
	game.fall=ImageTexture.create_from_image(Image.load_from_file(dir+"colleagues-fall-v1.png"))
	root.add_child(game)
	game.set_process(false)
	DirAccess.make_dir_recursive_absolute("/tmp/tape03")
	for i in 234:
		game.pose(i/24.)
		await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image()
		if i==0: print(img.get_size())
		img.convert(Image.FORMAT_RGB8)
		var out:=FileAccess.open("/tmp/tape03/%03d.rgb"%i,FileAccess.WRITE)
		out.store_buffer(img.get_data())
	quit()
