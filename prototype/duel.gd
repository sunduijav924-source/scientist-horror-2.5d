extends RefCounted
## №1 fires once, right after hall_entry.gd (Claude, 2026-12-23). The arm is turned from the
## approved hold cel, the fall reuses №2's approved wake-up cels backwards. Bloodless until
## the user decides. Rebuild art with scientist-art/concepts/ending/build_art.py.
const AIM := preload("res://ending/aim.png")
const Wakeup := preload("res://wakeup.gd")
const SHOT := .42
const DONE := 3.1
const STOP_X := 1300.  # №1 keeps this distance until it is over
# After the shot: seconds, wakeup pose, x offset from №2's last standing point.
const FALL := [[.34, 3, 46.], [.56, 2, 66.], [.80, 1, 92.], [1.06, 0, 104.]]
var time := -1.

func active() -> bool:
	return time >= 0. and time < DONE

func finished() -> bool:
	return time >= DONE

func fired() -> float:
	return time - SHOT

func waiting(game) -> bool:
	return game.character == 1 and game.phase == game.EXIT and game.entry.finished() and time < 0.

func ready(game) -> bool:
	return waiting(game) and game.gun_state == game.Gun.EQUIPPED and not game.drawing_gun()

func start(game):
	time = 0.
	game.facing = 1
	game.walking = false
	game.frame = 0

func advance(delta: float):
	time = minf(DONE, time+delta)

func flash() -> float:
	return 1.-smoothstep(0., .09, fired()) if fired() >= 0. else 0.

## Cell in aim.png, or -1 for the ordinary lowered pistol.
func aim_pose() -> int:
	if time < .1 or time > 2.5: return -1
	if time < .22 or time > 2.3: return 0
	return 2 if fired() >= 0. and fired() < .16 else 1

func muzzle(feet: Vector2) -> Vector2:
	return feet + Vector2(69, -247)  # tip of the barrel in the recoil cel

func paint_flash(game, feet: Vector2):
	var f := flash()
	if f <= 0.: return
	var at := muzzle(feet)
	for i in range(16, 0, -1):
		game.draw_circle(at, 15.*i, Color(1., .87, .62, .035*f))
	var star := PackedVector2Array()
	for p in [Vector2(0,-4),Vector2(17,-19),Vector2(22,-9),Vector2(70,-17),Vector2(25,3),Vector2(24,15),Vector2(2,5)]:
		star.append(at+p*f)
	game.draw_colored_polygon(star, Color("fff3da"))

func paint_second(game):
	var base := Vector2(game.entry.CENTERS.back(), game.FLOOR_Y)
	var t := fired()
	if t < FALL[0][0]:
		# He rocks back on his heels before the knees give way.
		var hit := smoothstep(0., .12, t)
		game.entry.paint(game, 14.*hit, .1*hit)
		return
	var step: Array = FALL[0]
	for entry in FALL:
		if t >= entry[0]: step = entry
	var pose: Array = Wakeup.POSES[step[1]]
	var size: Vector2 = pose[1].size*pose[3]
	var feet := base + Vector2(step[2], 4)
	game.draw_set_transform(feet-Vector2(0,5), 0, Vector2(size.x*.5, 9))
	game.draw_circle(Vector2.ZERO, 1, Color("03050ac4"))
	game.draw_set_transform(feet, 0, Vector2(-1,1))
	game.draw_texture_rect_region(pose[4], Rect2(Vector2(-size.x*.5,-size.y), size), pose[1], game.room_tint(feet.x))
	game.draw_set_transform(Vector2.ZERO)
