extends SceneTree
# From prototype run godot --headless --script ../scientist-art/concepts/pickup/build_hold.gd
func _initialize():
	var art := Image.load_from_file(get_script().resource_path.get_base_dir()+"/hold-v1.png")
	var atlas := Image.create(3*368,3*460,false,Image.FORMAT_RGBA8)
	# Foot anchors from the approved 24 fps preview.
	for i in 6:
		var origin := Vector2i([302,751,1224,302,750,1227][i]-184,18+512*(i/3))
		for y in 460:
			for x in range(92,294):
				var c := art.get_pixelv(origin+Vector2i(x,y))
				# Separate blue paper from neutral graphite and warm skin.
				c.a = 1.-smoothstep(11.,18.,float(c.b8-c.r8))
				atlas.set_pixel(368*(i%3)+x,460*(i/3)+y,c)
	var walk := Image.load_from_file("res://walk.png")
	walk.resize(1472,490,Image.INTERPOLATE_LANCZOS)
	for i in 3:
		var dst := Vector2i(368*i,920)
		var stride := walk.get_region(Rect2i((i+1)*368,13,368,460))
		var bob := 6 if i == 1 else 11
		for y in range(240,460):
			var width := mini(184, 29 + (y-240))
			atlas.blit_rect(stride,Rect2i(184-width,y,width*2,1),dst+Vector2i(184-width,y))
		atlas.blend_rect(atlas,Rect2i(736,460,368,345),dst+Vector2i(0,bob))
	atlas.save_png("res://inventory/hold.png")
	quit()
