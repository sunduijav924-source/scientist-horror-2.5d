extends Node2D
## The fuses are a draft until the upper breaker accepts the circuit.
signal connected
const BACK := preload("back.png")
const PARTS := preload("parts.png")
const SCALE := 846. / 941.
const OFFSET := Vector2((1860.-1672.*SCALE)*.5,0)
const WARD := 3
const UPPER := 4
const RESET := 5
# Wires from left to right lead to C, A, B on the handwritten diagram.
const TARGET := [2,0,1]
const AREAS := [Rect2(677,470,112,224),Rect2(845,470,112,224),Rect2(1013,470,112,224),
	Rect2(1210,313,224,161),Rect2(1210,528,224,161),Rect2(1434,852,186,72)]
var face := SystemFont.new()
var fuses := [0,1,2]
var isolated := false
var selected := -1
var focus := -1
var rejected := false
var message := ""
var success := 0.

func _ready():
	face.font_names = PackedStringArray(["DejaVu Serif","Noto Serif"])
	reset()

func reset():
	hide()
	fuses = [0,1,2]
	isolated = false
	selected = -1
	rejected = false
	success = 0.
	message = "Тасгийн гэрлийг унтрааж байж гал хамгаалагчийг сольж болно."

func open():
	focus = -1
	show()
	queue_redraw()

func choose(i:int):
	if i < 0 or success > 0.: return
	rejected = false
	match i:
		RESET:
			reset()
			open()
		WARD:
			isolated = not isolated
			selected = -1
			message = "Хоёр гал хамгаалагч сонгож байрыг нь соль." if isolated else "Тасгийн гэрэл аслаа. Гал хамгаалагчид түгжээтэй."
		UPPER:
			if not isolated:
				message = "Эхлээд тасгийн тэжээлийг салга."
			elif fuses != TARGET:
				rejected = true
				message = "Холболт буруу байна. Утас бүр хаана хүрч байгааг шалга."
			else:
				selected = -1
				focus = -1
				message = "Дээд давхарт тэжээл очлоо. Тасгийн гэрэл унтарлаа."
				success = 1.8
				connected.emit()
		_:
			if not isolated:
				message = "Түгжээтэй байна. «Тасаг» товчийг дарж унтраа."
			elif selected < 0:
				selected = i
				message = "Байрыг нь солих гал хамгаалагчийг сонго."
			else:
				var previous: int = fuses[i]
				fuses[i] = fuses[selected]
				fuses[selected] = previous
				selected = -1
				message = "Холболтоо шалгаад «Дээд давхар» товчийг дар."
	queue_redraw()

func advance(delta:float):
	if success <= 0.: return
	success -= delta
	if success <= 0.: hide()

func key(code:Key):
	if code == KEY_ESCAPE:
		hide()
		return
	if success > 0.:
		if code in [KEY_E, KEY_ENTER, KEY_SPACE]: hide()
		return
	match code:
		KEY_R: choose(RESET)
		KEY_TAB,KEY_RIGHT,KEY_DOWN: focus = (focus+1)%AREAS.size()
		KEY_LEFT,KEY_UP: focus = posmod(focus-1,AREAS.size()) if focus >= 0 else RESET
		KEY_E,KEY_ENTER,KEY_SPACE: choose(focus)
	queue_redraw()

func _input(event:InputEvent):
	if not visible or not event is InputEventMouse: return
	get_viewport().set_input_as_handled()
	if success > 0.: return
	var p: Vector2 = (get_global_transform_with_canvas().affine_inverse()*event.position-OFFSET)/SCALE
	var hit := -1
	for i in AREAS.size():
		if AREAS[i].has_point(p): hit = i
	if focus != hit:
		focus = hit
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		choose(hit)

func _draw():
	draw_rect(Rect2(0,0,1860,846),Color("030409"))
	draw_set_transform(OFFSET,0,Vector2.ONE*SCALE)
	draw_texture(BACK,Vector2.ZERO)
	for i in 3:
		var crop := Rect2(fuses[i]*160,244 if i == selected else 0,160,244)
		draw_texture_rect_region(PARTS,Rect2(645+i*168,466,160,244),crop)
	var ward := 0 if isolated else 1
	var upper := 1 if success > 0. else (2 if rejected else 0)
	draw_texture_rect_region(PARTS,Rect2(1176,309,260,200),Rect2(260*ward,488,260,200))
	draw_texture_rect_region(PARTS,Rect2(1176,524,260,200),Rect2(260*upper,688,260,200))
	if isolated: draw_rect(Rect2(0,0,1672,833),Color("0208182b"))
	if focus >= 0: draw_rect(AREAS[focus],Color("e8bb78"),false,2.)
	draw_string(face,Vector2(17,897),"Esc   Буцах",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("bcaa92"))
	draw_string(face,Vector2(208,897),message,HORIZONTAL_ALIGNMENT_CENTER,1250,27,Color("d7cdbd"))
	if success <= 0.:
		draw_string(face,Vector2(1434,897),"R   Дахин",HORIZONTAL_ALIGNMENT_CENTER,186,24,Color("bcaa92"))
