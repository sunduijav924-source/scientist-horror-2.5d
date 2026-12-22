extends RefCounted
# Use the silhouette from the first Camera 03 pose, with a visible grip.
const SHEET = preload("res://camera/actors-gun.png")
const DARK := Color("111016")
const EDGE := Color("999597")

static func draw(canvas:Node2D, center:Vector2, floor_item:bool, gleam:=0.):
	if floor_item:
		canvas.draw_set_transform(center+Vector2(0,5),0,Vector2(44,11))
		canvas.draw_circle(Vector2.ZERO,1.,Color("06060aab"))
	canvas.draw_set_transform(center,-.12 if floor_item else -.23,Vector2(1.,.49) if floor_item else Vector2.ONE)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-28,-11),Vector2(-4,-12),Vector2(-15,21),
		Vector2(-33,20),Vector2(-24,-6)]),DARK)
	canvas.draw_polyline(PackedVector2Array([Vector2(-26,-7),Vector2(-33,20),Vector2(-15,21),
		Vector2(-7,-7)]),EDGE,1.4,true)
	canvas.draw_polyline(PackedVector2Array([Vector2(-9,4),Vector2(7,3),Vector2(10,-10)]),Color("66616a"),2.,true)
	canvas.draw_line(Vector2(-26,16),Vector2(-20,-3),Color("48434a"),4.)
	canvas.draw_texture_rect_region(SHEET,Rect2(-29,-24,65,16),Rect2(442,124,65,16),Color(1.6,1.6,1.65))
	canvas.draw_line(Vector2(-21,-20),Vector2(33,-20),Color("e2ccaa"),1.8,true)
	canvas.draw_line(Vector2(34,-20),Vector2(34,-9),EDGE,1.4,true)
	canvas.draw_set_transform(Vector2.ZERO)
	if gleam>0:
		var point:=center+Vector2(28,-13)
		canvas.draw_line(point-Vector2(10,0),point+Vector2(10,0),Color("ffe3aa",gleam),1.5,true)
		canvas.draw_line(point-Vector2(0,6),point+Vector2(0,6),Color("ffe3aa",gleam),2,true)
