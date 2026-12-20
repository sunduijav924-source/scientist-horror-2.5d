extends SceneTree

const CameraScene = preload("res://camera/security_camera.tscn")
const EPS := .001

func _initialize():
	run.call_deferred()

func run():
	var camera = CameraScene.instantiate()
	root.add_child(camera)
	camera.playing = false
	var previous = camera._left_arm(2.04)
	for ms in range(2040,3941):
		var t := ms/1000.
		var arm = camera._left_arm(t)
		var depth: float = camera._travel(t)
		var face: Vector2 = camera.BUTTON_FACE+Vector2(depth,0)
		var issue := ""
		if absf(arm.shoulder.distance_to(arm.elbow)-camera.UPPER)>EPS or absf(arm.elbow.distance_to(arm.wrist)-camera.LOWER)>EPS:
			issue = "Sleeve length changed"
		elif t<=2.96 and (arm.elbow.x+EPS<previous.elbow.x or arm.tip.x+EPS<previous.tip.x):
			issue = "Elbow or hand moved backwards during the reach"
		elif t<camera.CONTACT and arm.tip.y>previous.tip.y+EPS:
			issue = "Hand dropped during the lift"
		elif t>=2.96 and t<=3.24 and absf(depth-camera.TRAVEL)>EPS:
			issue = "Button did not stay pressed"
		elif t>=camera.CONTACT and t<=camera.RELEASE:
			if arm.curl>EPS or arm.tip.distance_to(face)>EPS:
				issue = "Finger lost contact with the moving button"
		elif depth!=0. or arm.tip.x>face.x+EPS:
			issue = "Finger passed through the button"
		if not issue.is_empty():
			push_error("%s at %.3f s" % [issue,t])
			quit(1)
			return
		previous = arm
	# Check the actual Krita pixels as well as the wide shot's joint positions.
	var sheet: Image = camera.PRESS.get_image()
	for i in camera.PRESS_COUNT:
		var t: float = (camera.PRESS_FIRST+i)/camera.FPS
		camera.seek(t)
		var cel := sheet.get_region(Rect2i(camera._press_region()))
		var bounds := cel.get_used_rect()
		var inside := Rect2i(Vector2i.ZERO,cel.get_size()).encloses(bounds.grow(1))
		if camera._press_index()!=i or camera.zoom<=1.0 or not bounds.has_area() or not inside:
			push_error("Missing or cropped Krita cel %d" % i)
			quit(1)
			return
		if t>=camera.CONTACT and t<=camera.RELEASE:
			var face: Vector2 = camera.BUTTON_FACE+Vector2(camera._travel(t),0)
			var point: Vector2 = camera.shift+face*camera.zoom-camera.PRESS_ORIGIN
			if absf(bounds.end.x-point.x)>1.5 or cel.get_pixel(bounds.end.x-2,roundi(point.y)).a<.25:
				push_error("Krita fingertip misses button in frame %d" % i)
				quit(1)
				return
	print("PASS: 34 Krita cels, contact pixels, left sleeve lengths, forward lift, press, hold, release")
	quit()
