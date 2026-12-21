extends RefCounted

signal shattered(at: Vector2)

enum { DESK, HELD, WINDUP, FLIGHT, BROKEN }
const RELEASE := .18
const GRAVITY := 1560.0
const LIFT := 310.0
const SPEED := 640.0
const RADIUS := 22.0
var state := DESK
var time := 0.0
var origin := Vector2.ZERO
var impact := Vector2.ZERO
var duration := 0.0
var direction := 1

func throwing() -> bool:
	return state == WINDUP or (state == FLIGHT and time < .14)

func launch(feet: Vector2, facing: int, width: float):
	if state != HELD:
		return
	state = WINDUP
	time = 0
	direction = facing
	origin = feet + Vector2(139 * facing,-214)
	var edge := width - RADIUS if facing > 0 else RADIUS
	origin.x = clampf(origin.x,RADIUS,width-RADIUS)
	var drop := feet.y - RADIUS - origin.y
	var floor_time := (LIFT + sqrt(LIFT*LIFT + 2.0*GRAVITY*drop))/GRAVITY
	duration = minf(floor_time,absf(edge-origin.x)/SPEED)
	impact = position_at(duration)
	if duration == floor_time:
		impact.y = feet.y

func position_at(t: float) -> Vector2:
	return origin + Vector2(direction*SPEED*t, .5*GRAVITY*t*t-LIFT*t)

func advance(delta: float):
	if state == DESK or state == HELD:
		return
	time += delta
	if state == WINDUP and time >= RELEASE:
		state = FLIGHT
		time -= RELEASE
	if state == FLIGHT and time >= duration:
		state = BROKEN
		time -= duration
		shattered.emit(impact)

func draw_break(canvas: Node2D, floor_y: float):
	if state != BROKEN or time > 1.35:
		return
	var wave := minf(1.,time/.74)
	canvas.draw_set_transform(impact,0,Vector2(1,.26 if impact.y == floor_y else 1.))
	canvas.draw_arc(Vector2.ZERO,8+wave*152,0,TAU,64,Color(.76,.88,.98,.5*(1-wave)),2,true)
	for i in 18:
		var velocity := Vector2(sin(i*4.3)*228.,-85.-absf(cos(i*2.7))*243.)
		var p := impact + velocity*time + Vector2.DOWN*710.*time*time
		if p.y > floor_y:
			p.y = floor_y - float(i%6)
			p.x = impact.x + velocity.x * (sqrt(velocity.y*velocity.y+2840.*(floor_y-impact.y))-velocity.y)/1420.
		canvas.draw_set_transform(p,i+time*9 if p.y < floor_y-6 else i,Vector2.ONE)
		var shade := Color("c2d3df") if i%3 else Color("ffdcab")
		shade.a = .85*(1.-smoothstep(.55,1.35,time))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-4,1),Vector2(4+i%5,-1),Vector2(1,3)]),shade)
	canvas.draw_set_transform(Vector2.ZERO)
