extends RefCounted
## The echo room (Claude, 2026-12-24). He has the stone in his pocket, and here it shows: what
## he did six seconds ago walks after him. The echo has weight. A gate stays up only while its
## plates are pressed, so he stands on the plate first and is at the gate when the echo stands
## there. The second gate wants two people at once. Touching the echo tears the moment, and he
## is back where the stretch began. Nothing here kills: the threat is himself.
const DELAY := 6.
const PLATES := [560.,1240.,1720.]
const HALF := 62.
const GATES := [1000.,1960.]
const STARTS := [290.,1075.]
const PAPER_X := 400.
const TOUCH := 46.
const COLD := Color("9fc0ff")
const AMBER := Color("ffc26a")
var trail: Array = []  # [x, facing, frame], one for every sixtieth of a second
var due := 0.
var from := 290.
var up := [0.,0.]
var through := [false,false]
var tear := 0.
var told := false
var time := 0.

func reset():
	trail = []
	due = 0.
	from = STARTS[0]
	up = [0.,0.]
	through = [false,false]
	tear = 0.
	told = false

func enter(game):
	reset()
	from = game.x

func awake() -> bool:
	return trail.size() >= int(DELAY*60.)

func ghost() -> Array:
	return trail[0] if awake() else []

func pressed(game, i: int) -> bool:
	if absf(game.x-PLATES[i]) < HALF: return true
	return awake() and absf(ghost()[0]-PLATES[i]) < HALF

func limit(old: float, to: float) -> float:
	for i in 2:
		if up[i] > .75: continue
		if old <= GATES[i]-48.: to = minf(to,GATES[i]-48.)
		elif old >= GATES[i]+48.: to = maxf(to,GATES[i]+48.)
	return to

func advance(game, delta: float):
	time += delta
	tear = maxf(0.,tear-delta*1.3)
	# Nothing follows a man who has not moved yet.
	if trail.is_empty() and absf(game.x-from) < 24.: return
	due += delta*60.
	while due >= 1.:
		due -= 1.
		trail.append([game.x,game.facing,game.frame])
		if trail.size() > int(DELAY*60.): trail.pop_front()
	if awake() and not told:
		told = true
		game.subtitle.say("Энэ чинь... би.",3.)
	for i in 2:
		if not through[i] and game.x > GATES[i]+60.:
			through[i] = true
			# A clean start for the next stretch, unless the echo is still on its way through.
			if i == 0: from = STARTS[1]
	var hold := [pressed(game,0) or (up[0] > .75 and absf(game.x-GATES[0]) < 47.),through[1] or up[1] >= 1. or (pressed(game,1) and pressed(game,2))]
	for i in 2: up[i] = move_toward(up[i],1. if hold[i] else 0.,delta*(2.2 if hold[i] else 1.1))
	if awake() and absf(ghost()[0]-game.x) < TOUCH and not through[1]: snap(game)

func snap(game):
	tear = 1.
	trail = []
	due = 0.
	game.x = STARTS[1] if through[0] else STARTS[0]
	from = game.x
	game.facing = 1
	game.walking = false
	game.frame = 0
	game.subtitle.say("Би өөртөө хүрч болохгүй.",3.)

func input(game):
	if game.at_end(): game.set_room(game.ESCAPE,120)
	elif absf(game.x-PAPER_X) <= 80.: game.papers.read("echo")
	elif game.x <= 250.:
		game.set_room(game.STAIRS,1150)
		game.facing = -1

func prompts(game, at: Vector2):
	if game.at_end(): game.prompt.show_at(at,"Ослын гарц")
	elif absf(game.x-PAPER_X) <= 80.: game.show_item_hint(Vector2(PAPER_X,531),"Анхааруулга унших")
	elif game.x <= 250.: game.prompt.show_at(at,"Шат руу")

func paint_room(game):
	game.layout.paint(game)
	var ink := Color("05070c")
	var ground: float = game.room_floor
	for i in 3:
		var on := pressed(game,i)
		var sink := 5. if on else 0.
		game.draw_rect(Rect2(PLATES[i]-HALF-6.,ground-9.,HALF*2.+12.,15.),ink)
		game.draw_rect(Rect2(PLATES[i]-HALF,ground-9.+sink,HALF*2.,9.-sink),Color("5d4b38") if on else Color("33405f"))
		game.draw_line(Vector2(PLATES[i]-HALF,ground-9.+sink),Vector2(PLATES[i]+HALF,ground-9.+sink),AMBER if on else Color("8b9cc0"),3.)
		if on:
			for k in range(6,0,-1): game.draw_rect(Rect2(PLATES[i]-HALF-k*7.,ground-12.-k*9.,HALF*2.+k*14.,k*9.+6.),Color(AMBER,.018))
	for i in 2:
		var lift: float = smoothstep(0.,1.,up[i])*300.
		var top := ground-344.
		for k in 4:
			var bar: float = GATES[i]-22.+k*14.7
			game.draw_line(Vector2(bar,top),Vector2(bar,ground-2.-lift),ink,8.)
			game.draw_line(Vector2(bar-1.,top),Vector2(bar-1.,ground-3.-lift),Color("7486ad"),2.5)
		for y in [top+90.,ground-70.]:
			if y < ground-lift: game.draw_line(Vector2(GATES[i]-28.,y),Vector2(GATES[i]+28.,y),ink,7.)
		var lamp := Vector2(GATES[i],ground-370.)
		var tint := Color("5fd08a") if up[i] > .75 else Color("d9463c")
		for k in range(6,0,-1): game.draw_circle(lamp,k*7.,Color(tint,.04))
		game.draw_circle(lamp,6.,tint)
	paint_hum(game)
	paint_ghost(game)
	if tear > 0.: paint_tear(game)

func paint_hum(game):
	## The fork answers when there are two of him.
	var power := .3+.7*float(awake())
	for side in [-1.,1.]:
		for k in 3:
			var off: float = side*(4.+k*4.)*sin(time*47.+k)*power
			game.draw_rect(Rect2(1480.+side*79.-25.+off,96.,50.,300.),Color(1.,.72,.42,.035*power))
	for k in 3:
		var r := fposmod(time*90.+k*150.,450.)
		game.draw_arc(Vector2(1480,300),120.+r,PI*.80,PI*2.20,60,Color(COLD,.13*power*(1.-r/450.)),3.,true)

func paint_ghost(game):
	if not awake(): return
	var now: Array = ghost()
	var crop: Rect2 = game.FIRST_STEPS[now[2]]
	var size: Vector2 = crop.size*(game.BODY_HEIGHT/crop.size.y)
	var feet := Vector2(now[0],game.room_floor)
	for k in range(7,0,-1): game.draw_circle(feet-Vector2(0,150),k*22.,Color(COLD,.012))
	# Three passes that do not quite meet, like a print out of register.
	for pass_at in [[-7.,.16,Color(.45,.62,1.)],[7.,.16,Color(1.,.62,.42)],[0.,.62,Color(1.15,1.35,1.9)]]:
		var tint: Color = pass_at[2]
		tint.a = pass_at[1]*(.82+.18*sin(time*13.+pass_at[0]))
		game.draw_set_transform(feet+Vector2(pass_at[0]+sin(time*21.)*1.5,0),0,Vector2(now[1],1))
		game.draw_texture_rect_region(game.WALK,Rect2(Vector2(-size.x*.5,-size.y),size),crop,tint)
	game.draw_set_transform(Vector2.ZERO)

func paint_tear(game):
	var view: Rect2 = game.layout.view()
	game.draw_rect(view,Color(COLD,.34*tear))
	for i in 14:
		var y := fposmod(i*137.3+time*900.,846.)
		game.draw_rect(Rect2(view.position.x,y,view.size.x,2.+i%5*3.),Color(1,1,1,.20*tear))
