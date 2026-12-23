extends Node2D
## Staged walk through the actual long backgrounds without story triggers.
const Hall = preload("res://hall.gd")
const Layout = preload("res://rooms/layout.gd")
const ROOMS := ["morgue","office","canteen","lift","vent"]
const STARTS := [0.,10.,16.,22.,28.,34.]
const FROM := [160.,920.,1650.,865.,1560.]
const DIR := [1,1,-1,1,-1]
var layout := Layout.new()
var paint := ShaderMaterial.new()
var clock := 0.
var paused := false
var actor:Texture2D

func _ready():
	paint.shader = preload("res://rooms/long_paint.gdshader")
	material = paint
	seek(0.)

func _process(delta):
	if not paused: seek(clock+delta,delta)

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			seek([0.,5.,10.,16.,22.,28.][event.physical_keycode-KEY_1])
		KEY_SPACE: paused = not paused
		KEY_ESCAPE: get_tree().quit()

func _draw():
	layout.paint(self)

func seek(t:float,delta:=0.):
	clock = fposmod(t,STARTS[-1])
	var i := STARTS.bsearch(clock,false)-1
	var part:float = clock-STARTS[i]
	var dir:int = DIR[i]
	var step := part*Hall.SPEED
	var x:float = FROM[i]+step*dir
	if layout.name != ROOMS[i] or delta == 0.:
		layout.name = ROOMS[i]
		layout.width = Layout.DATA.data[layout.name].width
		layout.floor_y = Layout.DATA.data[layout.name].floor
		layout.cam = layout.aim(x,dir)
		queue_redraw()
	else:
		layout.follow(x,dir,delta)
	position.x = -roundf(layout.cam)
	var second := i in [0,3,4]
	var index := int(step/42.)%4
	var poses := Hall.STEPS if second else Hall.FIRST_STEPS
	var crop:Rect2 = poses[([1,2,0,2] if second else [1,2,3,2])[index]]
	actor = Hall.TRAVELLER if second else Hall.WALK
	$Sources.configure(paint,layout.name,Vector2(x,layout.floor_y),actor,crop,crop.size*(Hall.BODY_HEIGHT/crop.size.y),dir)
