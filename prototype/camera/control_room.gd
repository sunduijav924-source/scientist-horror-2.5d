extends RefCounted

const ROOM = preload("res://camera/control-room.png")
const POSTER = preload("res://camera/poster.png")
const SIZE := Vector2(1860,846)
const SCREEN := Vector2(951,506)
const DOOR_X := 200.
const ZOOM_TIME := .46

# The poster follows the curved glass in the original 1877 x 838 painting.
static func paint(canvas:Node2D, layout, time:float, zoom:float):
	var t := smoothstep(0.,1.,zoom)
	var magnification := pow(13.,t)
	var middle := Vector2(layout.cam,0)+SIZE*.5
	var offset := middle - middle.lerp(layout.spot(SCREEN),t)*magnification
	canvas.draw_set_transform(offset,0,Vector2.ONE*magnification)
	layout.paint(canvas)
	canvas.draw_set_transform(offset+layout.spot(Vector2.ZERO)*magnification,0,SIZE/ROOM.get_size()*layout.scale*magnification)
	var edge := PackedVector2Array([Vector2(889,451),Vector2(916,446),Vector2(1005,446),
		Vector2(1029,452),Vector2(1036,478),Vector2(1034,540),Vector2(1026,553),
		Vector2(998,557),Vector2(912,557),Vector2(889,552),Vector2(883,535),Vector2(883,472)])
	var uv := PackedVector2Array()
	for point in edge:
		uv.append((point-Vector2(838,445))/Vector2(247,114))
	canvas.draw_polygon(edge,PackedColorArray([Color(.87,1.,1.,.87+.025*sin(time*16.))]),uv,POSTER)
	for y in range(454,551,3):
		canvas.draw_line(Vector2(889,y),Vector2(1030,y),Color("07121f46"))
	canvas.draw_set_transform(Vector2.ZERO)
	if zoom > 0.:
		canvas.draw_rect(layout.view(),Color(Color.BLACK,smoothstep(.65,1.,zoom)))
