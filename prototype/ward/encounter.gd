extends "res://ward/subject_a.gd"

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
# With the lights out it walks the whole ward by ear. Someone who stands still is only wall.
var dark := false
var low := 1150.
var high := 1580.

func _ready():
	super._ready()
	show_behind_parent = true
	set_process(false)
	set_process_unhandled_key_input(false)

func restart(is_stairs:bool, is_dark := false, from_right := false):
	stairs = is_stairs
	dark = is_dark
	low = room.to(430. if dark else 1150.)
	high = room.to(1580.)
	mode = PATROL
	center = room.to(600. if dark else 1500.)
	target = high if dark else low
	heading = 1. if dark else -1.
	turn = 1. if dark else 0.
	wait = 0.
	clock = 0.
	cycle = 0.
	step_length = 105.
	pace = 0.
	if from_right and not dark:
		# Never beside the door he comes through: far off, walking away.
		low = room.to(430.)
		center = room.to(700.)
		target = low
	queue_redraw()

## Rooms outside the ward. The caller moves the creature itself (rooms/lower_floor.gd).
const B := preload("res://ward/b.png")  # subjects/b/build_b.py, from the approved painting
var room = null  # rooms/layout.gd
var crawler := false
var door_open := 0.  # №17's own door, which he comes home through

func in_front(on: bool):
	## He passes before the curtain, not behind it. The hall paints the room meanwhile.
	if show_behind_parent == on:
		show_behind_parent = not on
		queue_redraw()

func paint_doorway():
	## The leaf swings away from the frame and leaves the dark behind it.
	var hole: Rect2 = room.area(Rect2(1597,357,154,430))
	hole.position.y -= position.y
	var leaf := lerpf(hole.size.x,26.,door_open)
	draw_rect(hole,Color("04060c"))
	draw_colored_polygon(PackedVector2Array([Vector2(hole.end.x-leaf,hole.position.y+14.*door_open),Vector2(hole.end.x,hole.position.y),
		hole.end,Vector2(hole.end.x-leaf,hole.end.y+10.*door_open)]),Color("28324c"))
	draw_line(Vector2(hole.end.x-leaf,hole.position.y+14.*door_open),Vector2(hole.end.x-leaf,hole.end.y+10.*door_open),Color("6f82ac"),4.)
	draw_line(Vector2(hole.position.x,hole.end.y),Vector2(hole.position.x-190.*door_open,hole.end.y+34.),Color("6f82ac38"),7.)

func stage(layout, is_crawler := false):
	room = layout
	crawler = is_crawler
	door_open = 0.
	position.y = room.floor_y-GROUND
	visible = true
	stairs = false
	dark = false
	mode = PATROL
	center = -900.
	pace = 0.
	cycle = 0.
	queue_redraw()

func unstage():
	in_front(false)
	crawler = false
	position.y = 0.

func slide(cam: float):
	for child in get_children(): child.position = Vector2(cam,-position.y)

func place(at: float):
	center = at
	heading = 1.
	turn = 1.
	pace = 0.

func glide(goal: float, speed: float, delta: float):
	if absf(goal-center) > 1.: heading = signf(goal-center)
	turn = move_toward(turn,(heading+1.)*.5,delta*4.)
	var old := center
	center = move_toward(center,goal,speed*delta)
	var travel := absf(center-old)
	step_length = move_toward(step_length,155. if speed > 200 else 105.,delta*210.)
	cycle += travel*PI/step_length
	pace = move_toward(pace,speed if travel > 0 else 0.,delta*2100.)
	queue_redraw()

func paint_crawler(on: Node2D = self, drop := 0.):
	var i := int(cycle/TAU*8.)%8
	var size := Vector2(560,230)*1.12
	# Painted facing left. Its body trails behind the hands.
	on.draw_set_transform(Vector2(center,GROUND+6.+drop),0,Vector2(1. if heading < 0. else -1.,1))
	on.draw_texture_rect_region(B,Rect2(-size.x*.24,-size.y*.925,size.x,size.y),Rect2((i%4)*560,floori(i/4.)*230,560,230),Color(1.25,1.25,1.3))
	on.draw_set_transform(Vector2.ZERO)

func hear(point:Vector2):
	target = clampf(point.x,125,room.width-150.)
	mode = ALERT
	wait = .55

func advance(player:float, hidden:bool, moving:bool, delta:float, loud := false) -> bool:
	clock += delta
	wait = maxf(0,wait-delta)
	var gap := player-center
	if dark and not moving and not (mode == CHASE and absf(gap) < 170.): hidden = true
	var sees := not dark and gap*heading > 0 and absf(gap) < 380
	var hears := moving and absf(gap) < (520 if loud else 220) and mode == PATROL
	if hidden and mode == CHASE:
		mode = SEARCH
		wait = 2.
	if not hidden and (sees or hears) and mode not in [ALERT,RUSH]:
		mode = CHASE
	var speed := 0.
	match mode:
		PATROL:
			if center == target:
				target = high if target < (low+high)*.5 else low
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
				target = high if dark else room.to(1500.)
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
	if show_behind_parent: room.paint(self,Vector2(0,-position.y))
	if door_open > 0.: paint_doorway()
	if crawler:
		paint_crawler()
		return
	if stairs: return
	var strength := clampf(pace/94.,0.,1.)
	var run := smoothstep(100.,430.,pace)
	var alert := smoothstep(0.,.24,wait) if mode == ALERT else 0.
	var stop := smoothstep(0.,.5,wait)*smoothstep(0.,.3,6.-wait) if mode == SEARCH else 0.
	subject_pose(center,ankle(cycle,strength,run),ankle(cycle+PI,strength,run),
		strength-run,cycle,run,cycle,turn,turn,alert,0.,stop,clock)

func idle(delta: float):
	pace = 0.
	clock += delta
