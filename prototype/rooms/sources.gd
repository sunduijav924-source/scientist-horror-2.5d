extends Node2D
## Markers are in the long paintings' world coordinates. Do not subtract camera pan.
@onready var rooms := {
	"stairs": $Stairs, "ward": $Ward, "workshop": $Workshop, "power": $Power,
	"holding": $Holding, "morgue": $Morgue, "vent": $Vent, "lift": $Freight,
	"rest": $Rest, "canteen": $Canteen, "office": $Office, "control": $Control,
	"escape": $Escape, "chrono": $Chrono, "chamber": $Chamber, "echo": $Echo,
	"archive": $Archive, "cryo": $Cryo
}

func configure(paint:ShaderMaterial, room:String, feet:Vector2, sheet:Texture2D,
		crop:Rect2, size:Vector2, direction:float, power_switched:=false, dark:=false, taken:=false):
	var lamp = $Machine if room.is_empty() else rooms[room]
	var other = null
	if room == "morgue":
		other = $Pharmacy
		if feet.x < 1410.:
			other = $Morgue
			lamp = $Pharmacy
	elif room.is_empty() and (taken or feet.x < 788.):
		lamp = $Ceiling
	lamp.apply(paint)
	if room.is_empty() and not taken:
		# Avoid a sudden colour change between the ceiling and machine.
		paint.set_shader_parameter("energy",smoothstep(0.,116.,absf(feet.x-788.)))
	elif room == "power" and power_switched:
		paint.set_shader_parameter("energy",.15)
	elif dark and room in ["ward","rest","canteen","chrono","archive","office"]:
		paint.set_shader_parameter("energy",0.)
	paint.set_shader_parameter("shared_room",other != null)
	if other:
		paint.set_shader_parameter("other_pool",Vector2(other.position.x+other.slope*(feet.y-other.position.y),other.spread))
		paint.set_shader_parameter("other_ink",Vector3(other.ink.r,other.ink.g,other.ink.b)*other.energy)
	var uv := crop.position/sheet.get_size()
	var span := crop.size/sheet.get_size()
	paint.set_shader_parameter("actor",sheet)
	paint.set_shader_parameter("atlas",Vector4(uv.x,uv.y,span.x,span.y))
	paint.set_shader_parameter("body",size)
	paint.set_shader_parameter("facing",direction)
	paint.set_shader_parameter("feet",feet)

# Tag the two lighting passes in UV.y so they can be drawn between the
# background, carried objects and foreground on Hall's existing canvas.
const FLOOR_UV := Vector2(0,-1)
const FIGURE_UV := Vector2(0,-2)

func layer(canvas:Node2D,rect:Rect2,tag:Vector2,texture:Texture2D):
	var points := PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
		rect.end,Vector2(rect.position.x,rect.end.y)])
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),PackedVector2Array([tag,tag,tag,tag]),texture)

func draw_actor(game,sheet:Texture2D,crop:Rect2,size:Vector2,feet:Vector2,direction:int,custom_pose:bool):
	var room:String = game.layout.name
	var dark:bool = (room == "ward" and game.route.dark(game)) or game.upper.dark(game)
	var ground := feet if room.is_empty() else Vector2(feet.x,game.room_floor)
	configure(game.material,room,ground,sheet,crop,size,direction,game.route.power,dark,game.ending.taken)
	var tint := Vector3(.98,1.01,1.12)  # a shade above the wall, as in lab-stairwell-v3
	if room.is_empty():
		# Hall already projects both the ceiling and machine shadows.
		tint = Vector3(.77,.79,.86)
	else:
		if dark: tint = Vector3(.37,.41,.52)
		# Hiding or climbing onto furniture must never turn off the room light.
		game.material.set_shader_parameter("shadow_strength",.15 if custom_pose else 1.)
		layer(game,Rect2(0,ground.y,game.layout.width,80.),FLOOR_UV,game.layout.picture)
	if custom_pose: return
	game.material.set_shader_parameter("coat_tint",tint)
	layer(game,Rect2(feet-size*Vector2(.5,1.),size),FIGURE_UV,sheet)
