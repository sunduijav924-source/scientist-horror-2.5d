extends Node2D

const HALL := preload("res://hall.tscn")
const Save := preload("res://save_game.gd")
const ITEMS := ["Шинэ тоглоом","Үргэлжлүүлэх","Тохиргоо","Бүтээгчид","Гарах"]
const CENTER := 1210.
const TOP := 390.
const GAP := 51.
const PAPER := Color("b7aeac")
const ACTIVE := Color("f6e6d3")
const RED := Color("cc3932")
enum { MAIN, SETTINGS, CREDITS }
var page := MAIN
var selected := 0
var can_resume := false
var leaving := false
var face := FontVariation.new()
@onready var movie:VideoStreamPlayer = $Entrance

func _ready():
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Serif","DejaVu Serif","Times New Roman"])
	face.base_font = font
	face.spacing_glyph = 1
	can_resume = not Save.read(Save.PATH).is_empty()

func choices() -> Array:
	if page == SETTINGS:
		return ["Цонхонд харуулах" if fullscreen() else "Бүтэн дэлгэц",
			"Хөдөлгөөн асаах" if movie.paused else "Хөдөлгөөн зогсоох","Буцах"]
	if page == CREDITS: return ["Буцах"]
	return ITEMS

func fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func enabled(i:int) -> bool:
	return page != MAIN or i != 1 or can_resume

func baseline(i:int) -> float:
	return TOP + GAP*(i+3 if page == CREDITS else i)

func back():
	selected = 2 if page == SETTINGS else 3
	page = MAIN
	queue_redraw()

func activate():
	if leaving or not enabled(selected): return
	if page == CREDITS:
		back()
	elif page == SETTINGS:
		match selected:
			0: get_window().mode = Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
			1: movie.paused = not movie.paused
			2: back()
	else:
		match selected:
			0,1:
				leaving = true
				var tree := get_tree()
				var result := tree.change_scene_to_packed(HALL)
				if result != OK:
					leaving = false
					push_error(error_string(result))
				elif selected == 1:
					tree.scene_changed.connect(resume_hall.bind(tree),CONNECT_ONE_SHOT)
				return
			2,3:
				page = SETTINGS if selected == 2 else CREDITS
				selected = 0
			4: get_tree().quit()
	queue_redraw()

# The menu is already freed when the new scene is ready.
static func resume_hall(tree:SceneTree):
	tree.current_scene.load_game()

func _input(event:InputEvent):
	if leaving: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_UP,KEY_W,KEY_DOWN,KEY_S:
				var step := -1 if event.physical_keycode in [KEY_UP,KEY_W] else 1
				selected = posmod(selected+step,choices().size())
				if not enabled(selected): selected = posmod(selected+step,choices().size())
				queue_redraw()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E:
				get_viewport().set_input_as_handled()
				activate()
			KEY_ESCAPE:
				if page != MAIN: back()
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var click := event is InputEventMouseButton
		if click and (not event.pressed or event.button_index != MOUSE_BUTTON_LEFT): return
		var point := get_global_transform_with_canvas().affine_inverse() * (event.position as Vector2)
		for i in choices().size():
			if enabled(i) and Rect2(CENTER-205,baseline(i)-37,410,GAP).has_point(point):
				selected = i
				queue_redraw()
				if click:
					get_viewport().set_input_as_handled()
					activate()
				return

func label_at(y:float,text:String,tint:Color,size:=28):
	draw_string(face,Vector2(CENTER-330,y),text,HORIZONTAL_ALIGNMENT_CENTER,660,size,tint)

func _draw():
	if page == CREDITS:
		label_at(TOP,"Цагийн зөрүү",ACTIVE)
		label_at(TOP+GAP,"Хөгжүүлэлтийн баг",PAPER,22)
		label_at(TOP+GAP*2,"sunduijav924-source  ·  mungunuu28  ·  sundui12",PAPER,20)
	var rows := choices()
	for i in rows.size():
		var y := baseline(i)
		var tint := ACTIVE if i == selected else PAPER
		if not enabled(i): tint = Color("766d70")
		label_at(y,rows[i],tint)
		if i == selected:
			var half := face.get_string_size(rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,28).x*.5
			for side in [-1.,1.]:
				var p := Vector2(CENTER+side*(half+16.),y-10.)
				draw_colored_polygon(PackedVector2Array([p,p+Vector2(side*26,-1),p+Vector2(side*6,3)]),RED)
