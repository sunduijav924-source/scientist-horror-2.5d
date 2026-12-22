extends Marker2D
## Position in the 930x423 painted room, with a separate pool on the floor.
@export var ink := Color("ffca7b")
@export var spread := 205.
@export var slope := 0.
@export_range(0.,1.) var energy := 1.

func apply(paint: ShaderMaterial):
	paint.set_shader_parameter("origin",position)
	paint.set_shader_parameter("ink",Vector3(ink.r,ink.g,ink.b))
	paint.set_shader_parameter("spread",spread)
	paint.set_shader_parameter("slope",slope)
	paint.set_shader_parameter("energy",energy)
