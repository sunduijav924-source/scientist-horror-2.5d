extends Node2D
## One black shape between the camera and him in every long room (Claude, 2026-12-24, trial).
## It slides past faster than the wall, which is where the depth comes from. It thins out when
## it would cover him or the creature, so it never hides anything he has to answer.
const SHAPES := [preload("res://rooms/close/front_cables.webp"),preload("res://rooms/close/front_column.webp"),preload("res://rooms/close/front_pipe.webp")]
const DEPTH := 1.38
const SIZE := 1.18
var game
var strength := 0.
# №17 once goes by on this side of the lamp, close enough to touch the camera. It does not
# turn its head, and nothing comes of it.
const NEAR := 1.72
var passer: Node2D

func _init(owner):
	game = owner
	z_index = 0

func shown() -> bool:
	# The film of the ending starts from the last room, and that frame has nothing in front.
	# Puzzles that have to be counted or read across the room, and the run, stay clear too.
	return game.layout.name != "" and game.layout.width > 2000. and game.phase not in [game.ESCAPE,game.CAUGHT,game.CHAMBER,game.CRYO,game.CHRONO,game.ECHO,game.VENT,game.REST]

func shape() -> int:
	return game.phase%SHAPES.size()

func at() -> float:
	## World x of its middle. In the middle of the room both layers agree.
	# Where the wall behind it has nothing to read.
	var place: float = {game.OFFICE: .45, game.HOLDING: .36}.get(game.phase,.40 if game.phase%2 else .62)
	var middle: float = game.layout.width*place
	var cam: float = roundf(game.layout.cam)
	return middle-(cam-(middle-930.))*(DEPTH-1.)

func pass_by():
	if passer: return
	passer = preload("res://ward/encounter.gd").new()
	passer.room = game.layout
	add_child(passer)
	passer.show_behind_parent = false
	passer.modulate = Color(.012,.014,.022,.97)
	passer.scale = Vector2.ONE*NEAR
	passer.center = 1860./NEAR+230.
	passer.heading = -1.
	passer.turn = 0.

func clear():
	if passer: passer.queue_free()
	passer = null

func advance(delta: float):
	if passer:
		passer.glide(-260.,150.,delta)
		passer.position = Vector2(roundf(game.layout.cam),1000.-passer.GROUND*NEAR)
		if passer.center < -250. or game.phase != game.ARCHIVE: clear()
	var near := absf(game.x-at())
	if game.encounter.visible: near = minf(near,absf(game.encounter.center-at()))
	strength = lerpf(strength,lerpf(.16,.97,smoothstep(120.,230.,near)),1.-exp(-7.*delta))
	queue_redraw()

func _draw():
	if not shown(): return
	var size: Vector2 = SHAPES[shape()].get_size()*SIZE
	draw_texture_rect(SHAPES[shape()],Rect2(at()-size.x*.5,423.-size.y*.5,size.x,size.y),false,Color(1,1,1,strength))
