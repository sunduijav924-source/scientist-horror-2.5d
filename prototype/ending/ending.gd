extends RefCounted
## The stone, the emergency exit and the last scene (Claude, 2026-12-23).
## User's decision: twenty years on, the world lies ruined by the war. The camera crosses it
## with nobody in sight and finds, last of all, the man the player used to control. He sits on
## the ground and says one line. Nothing names him. The ruins are painted by
## scientist-art/concepts/ending/paint_ruins.py.
const LAYERS := [preload("res://ending/ruins_sky.png"), preload("res://ending/ruins_far.png"),
	preload("res://ending/ruins_street.png"), preload("res://ending/ruins_near.png")]
const DEPTHS := [.12, .42, 1., 1.35]
const Wakeup := preload("res://wakeup.gd")
const HAND := preload("res://ending/stone_hand.png")
const GONE := preload("res://ending/stone_gone.png")
# Lower right study of rooms-v2.png, the approved emergency exit look.
const ROOMS := preload("res://rooms/rooms-v2.png")
const EXIT_ROOM := Rect2(934,429,924,416)
const BACKDROP := Color("1b2034")
const SCREEN := Rect2(0,0,1860,846)
const STONE := Vector2(1278,555)
const CLIMB := Vector2(1000,1420)  # the lit flight of stairs in the stairwell
const GROUND := 768.
const GATE_X := 1290.
const ROAD := 1700.
const SEAT := Vector2(2850,762)  # on the street layer, by the third fire
const LINE := "Би засах хэрэгтэй."
# White, he is gone, the empty ruins appear, the camera drifts, finds him, he speaks, black.
const WHITE := 2.4
const GONE_AT := 3.6
const REVEAL := 4.2
const PAN := 5.6
const STOP := 18.
const SPEAK := 19.6
const HUSH := 23.4
const BLACK := 25.4
const TITLE := 26.4
const DONE := 28.2
var taken := false
var showing := false
var time := -1.
var road := 0.  # how far the camera has moved along the street

func reset():
	taken = false
	showing = false
	time = -1.
	road = 0.

func near_stone(game) -> bool:
	return game.phase == game.EXIT and game.duel.finished() and not taken and absf(game.x-STONE.x) <= 105.

func at_climb(game) -> bool:
	return taken and game.phase == game.STAIRS and game.x >= game.to(CLIMB.x) and game.x <= game.to(CLIMB.y)

func at_gate(game) -> bool:
	return absf(game.x-game.to(GATE_X)) <= 130.

func take(game):
	taken = true
	showing = true
	# He needs the hand. The pistol goes back into the coat.
	game.gun_state = game.Gun.COLLECTED
	game.prompt.hide()

func leave(game):
	# The last scene has its own camera. The right end of the long room is the old painting.
	game.x -= game.layout.spans.back()[2]
	game.layout.pick(game,game.FINALE)
	game.slide()
	time = 0.
	road = 0.
	game.phase = game.FINALE
	game.prompt.hide()

func in_ruins() -> bool:
	return time >= GONE_AT

func advance(game, delta: float):
	time = minf(DONE, time+delta)
	game.facing = 1
	if time < WHITE:
		var old: float = game.x
		game.x = move_toward(old, GATE_X, 120.*delta)
		pace(game, game.x-old, [1,2,3,2])
	else:
		pace(game, 0., [])
	road = ROAD*smoothstep(PAN, STOP, time)

func pace(game, travel: float, cycle: Array):
	game.walking = travel != 0.
	game.frame = 0
	if game.walking:
		game.facing = 1 if travel > 0. else -1
		game.distance += absf(travel)
		game.frame = cycle[int(game.distance/42.)%4]

func figure(game, feet: Vector2, tint: Color):
	var crop: Rect2 = game.FIRST_STEPS[game.frame]
	var size: Vector2 = crop.size*(game.BODY_HEIGHT/crop.size.y)
	game.draw_set_transform(feet, 0, Vector2(game.facing,1))
	game.draw_texture_rect_region(game.WALK, Rect2(Vector2(-size.x*.5,-size.y),size), crop, tint)
	game.draw_set_transform(Vector2.ZERO)

func shadow(game, feet: Vector2, alpha := .75):
	game.draw_set_transform(feet, 0, Vector2(92,8))
	game.draw_circle(Vector2.ZERO, 1, Color(.012,.02,.04,alpha))
	game.draw_set_transform(Vector2.ZERO)

func exit_tint(at_x: float) -> Color:
	return Color("8d98b8").lerp(Color(1.12,1.2,1.2), 1.-smoothstep(60., 620., absf(at_x-GATE_X)))

func paint_exit(game):
	game.draw_texture_rect_region(ROOMS, SCREEN, EXIT_ROOM)
	var feet := Vector2(game.x, GROUND)
	shadow(game, feet)
	figure(game, feet, exit_tint(game.x))

func paint_seated(game):
	# He sits facing the fire. The cel is the approved one from his own first minute.
	var pose: Array = Wakeup.POSES[2]
	var size: Vector2 = pose[1].size*pose[3]*1.06
	var feet := SEAT-Vector2(road,0)
	if feet.x > 2100.: return
	game.draw_set_transform(feet-Vector2(0,5), 0, Vector2(size.x*.52,10))
	game.draw_circle(Vector2.ZERO, 1, Color(.012,.02,.04,.8))
	game.draw_set_transform(feet, 0, Vector2(-1,1))
	game.draw_texture_rect_region(pose[4], Rect2(Vector2(-size.x*.5,-size.y),size), pose[1],
		Color("a9b1cc").lerp(Color(1.55,1.14,.8), .6))
	game.draw_set_transform(Vector2.ZERO)

func paint_ruins(game, from: int, to: int):
	for i in range(from, to):
		game.draw_texture(LAYERS[i], Vector2(-road*DEPTHS[i], 0))

func paint_ash(game):
	# Ash falls with the wind. Position is a function of time, so replay is identical.
	for i in 90:
		var near := .4+.6*fmod(i*.618, 1.)
		var p := Vector2(fposmod(i*211.7-road*near-time*(26.+34.*near)+22.*sin(time*.9+i), 1900.)-20.,
			fposmod(i*97.3+time*(20.+38.*near), 880.)-20.)
		game.draw_circle(p, .8+1.7*near, Color(.72,.75,.82,.12+.3*near))

func paint_finale(game):
	var white := smoothstep(.5, WHITE, time)*(1.-smoothstep(REVEAL, PAN+.6, time))
	if in_ruins():
		paint_ruins(game, 0, 3)
		paint_seated(game)
		paint_ruins(game, 3, 4)
		paint_ash(game)
	else:
		paint_exit(game)
	if white > 0.:
		game.draw_rect(SCREEN, Color("e9edea", white))
	if not in_ruins():
		# A black cut-out against the light, until the light takes that too.
		var feet := Vector2(game.x, GROUND)
		var tint := exit_tint(feet.x).lerp(Color(.05,.055,.07), white)
		tint.a = 1.-smoothstep(WHITE, GONE_AT-.1, time)
		figure(game, feet, tint)
	var years := smoothstep(PAN+.8, PAN+1.8, time)*(1.-smoothstep(PAN+4.6, PAN+5.6, time))
	if years > 0.: game.caption(804, "20 жилийн дараа", 30, Color(game.PALE, years))
	var words := smoothstep(SPEAK, SPEAK+.5, time)*(1.-smoothstep(HUSH, HUSH+.6, time))
	if time > HUSH:
		game.draw_rect(SCREEN, Color(Color.BLACK, smoothstep(HUSH+.4, BLACK, time)))
	if words > 0.: game.caption(804, LINE, 32, Color(game.PALE, words))
	if time > TITLE:
		game.caption(410, "Цагийн зөрүү", 54, Color(game.PALE, smoothstep(TITLE, TITLE+1., time)))
	if time >= DONE:
		game.caption(520, "R   Дахин эхлэх          Esc   Гарах", 24, game.AMBER)

func paint_stone(game):
	game.draw_rect(SCREEN, BACKDROP)
	var size := HAND.get_size()*(846./HAND.get_height())
	game.draw_texture_rect(HAND, Rect2(Vector2(1860-size.x,0), size), false)
	game.caption(790, "E   Халаасандаа хийх", 25, game.AMBER)
