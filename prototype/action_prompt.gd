extends Node2D
## A world-space interaction label. The key stays on the actor even when the
## verb has to move to its left near the edge of the viewport.
const KEY_SIZE := 36.0
const INK := Color("191a20")
const PAPER := Color("c2c2c4e8")
const TYPE := Color("d1d0cfee")
const SHADOW := Color("070910ec")
var face := FontVariation.new()
var cap := StyleBoxFlat.new()
var verb := ""
var key := ""
var left := 0.0
var view := 0.0  # left edge of the screen in the room
var key_width := KEY_SIZE
var pointer := Vector2.ZERO

func _ready():
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Liberation Serif", "Times New Roman", "DejaVu Serif", "Noto Serif"])
	face.base_font = serif
	face.spacing_glyph = 2
	cap.bg_color = PAPER
	cap.set_corner_radius_all(5)
	cap.shadow_color = Color("03040ac9")
	cap.shadow_size = 4
	cap.shadow_offset = Vector2(1,2)
	hide()

func show_at(anchor: Vector2, action: String, button := "E", point_to := Vector2.INF, align_left := false):
	var tip := Vector2.ZERO if point_to == Vector2.INF else point_to - anchor.round()
	position = anchor.round()
	var width := face.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
	key_width = maxf(KEY_SIZE,face.get_string_size(button,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+16)
	var offset := key_width * .5 + 20
	if (align_left and position.x - view - offset - width > 20) or position.x - view + offset + width > 1840:
		offset = -offset - width
	if action != verb or key != button or offset != left or not visible or tip != pointer:
		pointer = tip
		key = button
		verb = action
		left = offset
		queue_redraw()
	show()

func show_pickup(item: Vector2, actor_x: float, action: String, clock: float):
	# Keep the key outside the silhouette, but the tip fixed to the object.
	var side := -1. if actor_x > item.x and item.x - view > 240. else 1.
	var gap := maxf(0., 88. + side*(actor_x-item.x))
	var anchor := item + Vector2(side*gap, -166. + 3.*sin(clock*3.))
	show_at(anchor, action, "E", item, side < 0.)

func _draw():
	if pointer != Vector2.ZERO:
		var end := pointer - Vector2(0,18)
		var path := PackedVector2Array([Vector2(0,KEY_SIZE*.5),Vector2(0,end.y-34),end])
		draw_polyline(path,SHADOW,4.,true)
		draw_polyline(path,Color("e1d9c6d9"),1.6,true)
		draw_circle(end,5.,SHADOW,true,-1.,true)
		draw_circle(end,3.,Color("ffdfa5"),true,-1.,true)
	var at := Vector2(left,9)
	draw_string_outline(face,at,verb,HORIZONTAL_ALIGNMENT_LEFT,-1,28,4,Color("07091088"))
	draw_string(face,at+Vector2(1,2),verb,HORIZONTAL_ALIGNMENT_LEFT,-1,28,SHADOW)
	draw_string(face,at,verb,HORIZONTAL_ALIGNMENT_LEFT,-1,28,TYPE)
	if key.is_empty():
		return
	var box := Rect2(-key_width*.5,-KEY_SIZE*.5,key_width,KEY_SIZE)
	draw_style_box(cap,box)
	draw_string(face,Vector2(box.position.x+1,8),key,HORIZONTAL_ALIGNMENT_CENTER,key_width,25,INK)
