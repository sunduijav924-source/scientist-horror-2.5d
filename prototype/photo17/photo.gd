extends Node2D
## The six torn edges are cut from the approved photograph, in screen coordinates.
signal completed
const SCRAPS := [preload("0.png"),preload("1.png"),preload("2.png"),
	preload("3.png"),preload("4.png"),preload("5.png")]
const ORIGINS := [Vector2(331,123),Vector2(494,115),Vector2(838,112),
	Vector2(338,412),Vector2(928,377),Vector2(574,435)]
const TRAY := [Vector2.ZERO,Vector2(1555,254),Vector2(171,257),
	Vector2(168,586),Vector2.ZERO,Vector2(1530,598)]
const INK := Color("ddd2bd")
const FILM := preload("arrival.ogv")
var movie := VideoStreamPlayer.new()
var face := SystemFont.new()
var masks: Array[BitMap] = []
var placed := []
var turns := []
var drag := -1
var cursor := Vector2.ZERO
var grab := Vector2.ZERO
var playing := false
var solved := false  # stays true through death, only a new game tears it again

func _ready():
	face.font_names = PackedStringArray(["Noto Serif","DejaVu Serif"])
	movie.expand = true
	movie.size = Vector2(1860,846)
	movie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	movie.stream = FILM
	movie.finished.connect(finish)
	add_child(movie)
	reset()

func reset():
	movie.stop()
	movie.hide()
	playing = false
	placed = [0,1,2,3,4,5] if solved else [0,4]
	turns = [0,0,0,0,0,0] if solved else [0,3,2,1,0,0]
	close()

func close():
	drag = -1
	hide()

func open():
	if masks.is_empty():
		for texture in SCRAPS:
			var mask := BitMap.new()
			mask.create_from_image_alpha(texture.get_image(),.4)
			masks.append(mask)
	cursor = get_local_mouse_position()
	show()
	if solved: play()
	queue_redraw()

func target(i:int) -> Vector2:
	return ORIGINS[i]+SCRAPS[i].get_size()*.5

func pose(i:int) -> Transform2D:
	var center:Vector2 = TRAY[i]
	var size := .7 if center.x < 330 else .84
	if i in placed:
		center = target(i)
		size = 1.
	elif i == drag:
		center = cursor-grab.rotated(turns[i]*PI*.5)
		size = 1.
	return Transform2D(turns[i]*PI*.5,Vector2.ONE*size,0.,center)

func pick() -> int:
	for i in SCRAPS.size():
		if i in placed: continue
		var p:Vector2 = pose(i).affine_inverse()*cursor+SCRAPS[i].get_size()*.5
		if Rect2(Vector2.ZERO,SCRAPS[i].get_size()).has_point(p) and masks[i].get_bit(int(p.x),int(p.y)):
			return i
	return -1

func key(code:Key):
	if playing:
		if code == KEY_ESCAPE: finish()
		return
	if code == KEY_ESCAPE:
		close()
	elif code == KEY_R:
		var i := drag if drag >= 0 else pick()
		if i >= 0: turns[i] = (turns[i]+1)%4
		queue_redraw()

func _input(event:InputEvent):
	if not visible or playing or not event is InputEventMouse: return
	cursor = get_global_transform_with_canvas().affine_inverse()*event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			drag = pick()
			if drag >= 0: grab = (cursor-TRAY[drag]).rotated(-turns[drag]*PI*.5)
		elif drag >= 0:
			if turns[drag] == 0 and pose(drag).origin.distance_to(target(drag)) < 65.:
				placed.append(drag)
			drag = -1
			if placed.size() == SCRAPS.size():
				solved = true
				play()
	get_viewport().set_input_as_handled()
	queue_redraw()

func play():
	playing = true
	movie.show()
	movie.play()
	if not movie.is_playing(): finish()

func finish():
	if not playing: return
	playing = false
	movie.stop()
	movie.hide()
	close()
	completed.emit()

func label(x:float,y:float,width:float,s:String,size:int,color:=INK):
	draw_string(face,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func scrap(i:int, highlight:bool):
	draw_set_transform_matrix(pose(i))
	var offset:Vector2 = -SCRAPS[i].get_size()*.5
	draw_texture(SCRAPS[i],offset,Color(1.18,1.14,1.06) if highlight else Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw():
	draw_rect(Rect2(0,0,1860,846),Color("04050ae0"))
	draw_rect(Rect2(347,124,900,598),Color("030406bd"))
	for i in SCRAPS.size():
		if i not in placed:
			draw_texture(SCRAPS[i],ORIGINS[i],Color(0,0,0,.75))
	draw_dashed_line(Vector2(350,725),Vector2(1240,710),INK*.6,1.,9.)
	for i in placed: scrap(i,false)
	var hover := pick()
	for i in SCRAPS.size():
		if i not in placed and i != drag: scrap(i,drag < 0 and hover == i)
	if drag >= 0: scrap(drag,true)
	label(490,72,610,"У Р А Г Д С А Н   Г Э Р Э Л   З У Р А Г",22)
	label(1050,72,110,"%d / 6" % placed.size(),21)
	label(536,791,280,"Чирж эвлүүлэх",23)
	for item in [[868,32,"R","Эргүүлэх"],[1105,52,"Esc","Буцах"]]:
		draw_rect(Rect2(item[0],768,item[1],31),INK)
		label(item[0],791,item[1],item[2],20,Color("141619"))
		label(item[0]+item[1],791,150,item[3],22)
