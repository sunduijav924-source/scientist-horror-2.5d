extends Node2D
## Independent art review. Uses the same walk poses as hall.gd.
const Hall = preload("res://hall.gd")
@export var art:Texture2D = preload("res://rooms/rooms-v2.png")
@export var cell_width := 929.
@export var rows := PackedFloat32Array([4.,428.])
@export var floors := PackedFloat32Array([391.,390.,377.,363.])
@export var reflection := 1.
const SECONDS := 5.
var paint := ShaderMaterial.new()
var clock := 0.
var paused := false
@onready var lights := get_children()

func _ready():
	paint.shader = preload("res://rooms/paint.gdshader")
	material = paint
	paint.set_shader_parameter("ratio",cell_width/929.)
	paint.set_shader_parameter("reflection",reflection)
	seek(0.)

func _draw():
	draw_texture_rect(art,Rect2(0,0,930,423),false)

func _process(delta):
	if not paused: seek(clock+delta)

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			var selected:int = event.physical_keycode-KEY_1
			if selected < lights.size(): seek(selected*SECONDS)
		KEY_SPACE: paused = not paused
		KEY_L:
			var light = lights[int(clock/SECONDS)]
			light.energy = 1. if light.energy == 0. else 0.
			seek(clock)
		KEY_ESCAPE: get_tree().quit()

func seek(t:float):
	clock = fposmod(t,lights.size()*SECONDS)
	var room := int(clock/SECONDS)
	var part := fposmod(clock,SECONDS)
	var second := room in [1,2,5]
	var dir := -1 if room in [1,3,5] else 1
	var step := 138. * part
	var x := (120. if dir == 1 else 810.) + step*dir
	var index := int(step/26.)%4
	var poses := Hall.STEPS if second else Hall.FIRST_STEPS
	var crop:Rect2 = poses[([1,2,0,2] if second else [1,2,3,2])[index]]
	var actor := Hall.TRAVELLER if second else Hall.WALK
	var uv := crop.position/actor.get_size()
	var span := crop.size/actor.get_size()
	paint.set_shader_parameter("actor",actor)
	paint.set_shader_parameter("atlas",Vector4(uv.x,uv.y,span.x,span.y))
	paint.set_shader_parameter("body",crop.size*(188./crop.size.y))
	paint.set_shader_parameter("facing",float(dir))
	paint.set_shader_parameter("feet",Vector2(x,380.))
	paint.set_shader_parameter("offset",Vector2(4+cell_width*(room%2),rows[room/2]))
	paint.set_shader_parameter("floor_y",floors[room])
	lights[room].apply(paint)
