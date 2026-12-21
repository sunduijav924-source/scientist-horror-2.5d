extends "res://ward/subject_a.gd"

const STAIRS = preload("res://ward/stairs.png")
enum { PATROL, ALERT, RUSH, SEARCH, CHASE }
var stairs := false
var mode := PATROL
var center := 1500.
var target := 1150.
var wait := 0.
var heading := -1.
var turn := 0.
var cycle := 0.
var step_length := 105.
var pace := 0.

func _ready():
	super._ready()
	show_behind_parent = true
	set_process(false)
	set_process_unhandled_key_input(false)

func restart(is_stairs:bool):
	stairs = is_stairs
	mode = PATROL
	center = 1500.
	target = 1150.
	heading = -1.
	turn = 0.
	wait = 0.
	clock = 0.
	cycle = 0.
	step_length = 105.
	pace = 0.
	queue_redraw()

func hear(point:Vector2):
	target = clampf(point.x,125,1710)
	mode = ALERT
	wait = .55

func advance(player:float, hidden:bool, moving:bool, delta:float) -> bool:
	clock += delta
	wait = maxf(0,wait-delta)
	var gap := player-center
	var sees := gap*heading > 0 and absf(gap) < 380
	var hears := moving and absf(gap) < 220 and mode == PATROL
	if hidden and mode == CHASE:
		mode = SEARCH
		wait = 2.
	if not hidden and (sees or hears) and mode not in [ALERT,RUSH]:
		mode = CHASE
	var speed := 0.
	match mode:
		PATROL:
			if center == target:
				target = 1580. if target < 1300 else 1150.
			speed = 94.
		ALERT:
			if wait <= 0: mode = RUSH
		RUSH:
			speed = 490.
			if center == target:
				mode = SEARCH
				wait = 6.
		SEARCH:
			if wait <= 0:
				mode = PATROL
				target = 1500.
		CHASE:
			target = player
			speed = 440.
	if target != center and mode != SEARCH:
		heading = signf(target-center)
	turn = move_toward(turn,(heading+1.)*.5,delta*4.)
	var old := center
	center = move_toward(center,target,speed*delta)
	var travel := absf(center-old)
	step_length = move_toward(step_length,155. if speed > 100 else 105.,delta*210.)
	cycle += travel*PI/step_length
	pace = move_toward(pace,speed if travel > 0 else 0.,delta*2100.)
	queue_redraw()
	return not hidden and (absf(player-center)<75 or gap*(player-center)<0)

func ankle(angle:float, strength:float, run:float) -> Vector3:
	# Plant for half a cycle. Cancel the hip travel exactly during contact.
	var u := fposmod(angle,TAU)/PI
	var progress := smoothstep(0.,1.,u) if u < 1. else 2.-u
	var offset := lerpf(29.*cos(angle-cycle),(progress-.5)*step_length,strength)
	return Vector3(center+heading*offset,-maxf(0.,sin(angle))*(32.+run*50.)*strength,heading)

func _draw():
	draw_texture_rect(STAIRS if stairs else ROOM,Rect2(0,0,1860,846),false)
	if stairs: return
	var strength := clampf(pace/94.,0.,1.)
	var run := smoothstep(100.,430.,pace)
	var alert := smoothstep(0.,.24,wait) if mode == ALERT else 0.
	var stop := smoothstep(0.,.5,wait)*smoothstep(0.,.3,6.-wait) if mode == SEARCH else 0.
	subject_pose(center,ankle(cycle,strength,run),ankle(cycle+PI,strength,run),
		strength-run,cycle,run,cycle,turn,turn,alert,0.,stop,clock)
