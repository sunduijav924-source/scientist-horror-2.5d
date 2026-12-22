extends RefCounted
## The first, normal-speed take of entry-motion-v1.mp4, including the
## empty doorway and the pause before the backward step.
const SHEET := preload("res://entry.png")
const TICKS := [12, 19, 25, 32, 48, 55, 85]
const CENTERS := [1710., 1510., 1450., 1350., 1500., 1540.]
const MAX_PLAYER_X := 1100.
const DURATION := 85./24.
var time := 0.

func finished() -> bool:
	return time >= DURATION

func pose() -> int:
	for i in TICKS.size():
		if time*24. + .00001 < TICKS[i]: return i-1
	return 5

func advance(game, delta: float):
	# If the player drew the pistol by the door, walk clear of the entrance.
	var previous:float = game.x
	game.x = move_toward(previous,minf(previous,MAX_PLAYER_X),game.SPEED*delta)
	game.walking = game.x > MAX_PLAYER_X
	if game.walking:
		game.facing = -1
		game.distance += previous-game.x
		game.frame = [1,2,3,2][int(game.distance/42.)%4]
		return
	game.frame = 0
	game.facing = 1
	time = minf(DURATION,time+maxf(0.,delta-(previous-game.x)/game.SPEED))

func paint(game, push := 0., tilt := 0.):
	var i := pose()
	if i < 0: return
	var feet := Vector2(CENTERS[i]+push,game.FLOOR_Y)
	var size := Vector2(240,284)*1.16
	var crop := Rect2((i%3)*240,(i/3)*284,240,284)
	game.draw_set_transform(feet,0,Vector2(98,8))
	game.draw_circle(Vector2.ZERO,1,Color("03050ab8"))
	game.draw_set_transform(feet,tilt)
	game.draw_texture_rect_region(SHEET,Rect2(-Vector2(size.x*.5,size.y-6),size),crop,game.room_tint(feet.x))
	game.draw_set_transform(Vector2.ZERO)
