extends SceneTree

const Study = preload("res://ward/subject_a.gd")

func _initialize():
	var rig := Study.new()
	for track in [Study.NEAR,Study.FAR]:
		var previous := rig.foot(track,0)
		for frame in range(1,481):
			var t := frame/60.
			var ankle := rig.foot(track,t)
			assert(ankle.y<=0)
			if ankle.y==0 and previous.y==0:
				assert(previous.x==ankle.x)
			assert(absf(rig.root_x(t)-ankle.x)<210)
			assert(absf(previous.z-ankle.z)<.18)
			previous=ankle
	rig.free()
	print("PASS: 480 frames, both ankles, floor contact and turns")
	quit()
