extends RefCounted
## The test chamber (Claude, 2026-12-24). One room in two times: warm and whole the evening
## before the accident, cold and torn open after it. A ring carries him over. After the blast
## the floor is gone but the lead shutter stands open. Before it the bridge is whole and the
## shutter is down. So he crosses then and leaves now. The far ring needs a valve that beats
## like the near one, and whole valves exist only before. №09 exists only after, and it feels
## steps, so watching the lamp has to be done standing still.
const BEFORE := preload("res://rooms/long/chamber_before.webp")
const AFTER := preload("res://rooms/long/chamber_after.webp")
const RINGS := [Vector2(590,540),Vector2(1960,540)]
const LAMPS := [Vector2(832,668),Vector2(2202,668)]
const SHELF := 1000.
const GAP := [1196.,1540.]
const SHUTTER := 2330.
const VALVES := [3,5,7]
const TRUE_BEAT := 5
const SHIFT := 1.15
const GLOW := Color("ffc26a")
const COLD := Color("8fb4ff")
var past := false
var tuned := false
var holding := 0
var burnt: Array = []
var choosing := false
var chosen := 0
var shift := -1.
var origin := Vector2.ZERO
var burn := 0.
var time := 0.

func reset():
	past = false
	tuned = false
	holding = 0
	burnt = []
	choosing = false
	chosen = 0
	shift = -1.
	burn = 0.

func enter(game):
	reset()
	show_time(game)
	game.lower.arriving = 9.
	game.upper.retry = game.SaveGame.snapshot(game)

func show_time(game):
	game.layout.picture = BEFORE if past else AFTER
	game.room_lights.rooms.chamber.ink = Color(1.,.78,.5) if past else Color(.62,.72,.92)
	game.encounter.queue_redraw()

func beat(count: int, at := -1.) -> float:
	## So many flashes, then a rest. The eye counts them.
	var t := fposmod(time if at < 0. else at,count*.44+1.35)
	if t > count*.44: return 0.
	return pow(maxf(0.,sin(fmod(t,.44)/.44*PI)),.7)

func near(game, at: float, reach := 95.) -> bool:
	return absf(game.x-at) <= reach

func limit(from: float, to: float) -> float:
	if past: return minf(to,SHUTTER)
	if from <= GAP[0]: return minf(to,GAP[0])
	if from >= GAP[1]: return maxf(to,GAP[1])
	return to

func busy() -> bool:
	return shift >= 0.

func turn_time(game, ring: int):
	shift = 0.
	origin = RINGS[ring]
	game.walking = false
	game.frame = 0
	game.lower.hunting = false

func input(game):
	if busy(): return
	if near(game,LAMPS[0].x): turn_time(game,0)
	elif near(game,LAMPS[1].x):
		if tuned: turn_time(game,1)
		elif holding == 0: game.lower.tell("Ламп нь алга. Энэ цагираг унтарсан.")
		elif holding == TRUE_BEAT:
			tuned = true
			holding = 0
			time = 0.
			game.lower.tell("Хоёр цагираг нэг хэмнэлээр цохилж байна.")
		else:
			burnt.append(holding)
			holding = 0
			burn = 1.
			game.lower.tell("Ламп шатчихлаа. Эхний цагирагийн гэрлийг тоол.")
	elif near(game,SHELF,75.):
		if not past: game.papers.read("ring")
		elif tuned: pass
		else:
			choosing = true
			while burnt.has(VALVES[chosen]): chosen = posmod(chosen+1,3)
	elif not past and game.at_end(): game.set_room(game.VENT,150)

func key(code: Key):
	match code:
		KEY_ESCAPE: choosing = false
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var by := -1 if code in [KEY_LEFT,KEY_A] else 1
			chosen = posmod(chosen+by,3)
			while burnt.has(VALVES[chosen]): chosen = posmod(chosen+by,3)
		KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			holding = VALVES[chosen]
			choosing = false

func advance(game, delta: float) -> bool:
	## True while nothing else in the room may move.
	time += delta
	burn = maxf(0.,burn-delta*.9)
	if shift >= 0.:
		shift += delta
		if shift < SHIFT: return true
		shift = -1.
		past = not past
		show_time(game)
		if not past:
			var far: bool = game.x > GAP[1]
			game.lower.come(game,1590. if far else -200.)
			game.lower.rest = 1.6 if far else 0.
	if past: game.lower.present = false
	return past

func rounds(game) -> Array:
	return [[1900.,150.,1.5],[1600.,150.,1.5]] if game.encounter.center > GAP[1] else [[540.,190.,2.2],[-200.,190.,4.5]]

func prompts(game, at: Vector2):
	if busy(): return
	if near(game,LAMPS[0].x): game.prompt.show_at(at,"Цагиргаар нэвтрэх")
	elif near(game,LAMPS[1].x):
		game.prompt.show_at(at,"Цагиргаар нэвтрэх" if tuned else "%d цохилттой ламп суулгах" % holding if holding else "Самбар үзэх")
	elif near(game,SHELF,75.):
		if not past: game.show_item_hint(Vector2(SHELF,560),"Хуудас унших")
		elif not tuned: game.show_item_hint(Vector2(SHELF,500),"Ламп солих" if holding else "Ламп авах")
	elif not past and game.at_end(): game.prompt.show_at(at,"Цаашаа")

func lamp(canvas: Node2D, at: Vector2, power: float, tint := GLOW):
	canvas.draw_circle(at,13.,Color("0b0d14"),true,-1.,true)
	canvas.draw_circle(at,11.,Color("2b241c").lerp(tint,power),true,-1.,true)
	canvas.draw_circle(at+Vector2(-3,-4),4.5,Color(1.,.93,.78,power),true,-1.,true)
	for k in range(9,0,-1): canvas.draw_circle(at,k*11.,Color(tint,.03*power))

func live(canvas: Node2D, at: Vector2, power: float):
	## Light runs along the inside of the ring with every beat.
	for k in 4: canvas.draw_arc(at,136.-k*7.,0,TAU,64,Color(GLOW,(.20-.045*k)*power),7.,true)
	for k in range(7,0,-1): canvas.draw_circle(at,k*20.,Color(GLOW,.013*power))

func paint_room(game):
	if busy(): paint_shift(game)
	var on := beat(TRUE_BEAT)
	live(game,RINGS[0],on)
	lamp(game,LAMPS[0],on)
	if tuned:
		live(game,RINGS[1],on)
		lamp(game,LAMPS[1],on)
	elif burn > 0.:
		lamp(game,LAMPS[1],burn*(.6+.4*sin(time*60.)),Color("ff7a4a"))
		for i in 7: game.draw_circle(LAMPS[1]+Vector2(sin(i*2.1)*18.,-30.-(1.-burn)*90.-i*9.),7.+i*2.,Color(.35,.37,.42,.12*burn))
	if past:
		# A valve that was taken leaves its socket empty.
		for i in 3:
			if holding == VALVES[i] or burnt.has(VALVES[i]) or (tuned and VALVES[i] == TRUE_BEAT):
				game.draw_rect(Rect2(956.+i*44.-15.,498,30,85),Color("2b251f"))

func paint_shift(game):
	## The other time opens out of the ring and swallows the room.
	var t := smoothstep(0.,1.,shift/SHIFT)
	var radius := 120.+t*t*1750.
	var other: Texture2D = AFTER if past else BEFORE
	var size := other.get_size()
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 96:
		var a := i*TAU/96.
		var torn := radius*(1.+.035*sin(i*5.+shift*30.)+.025*sin(i*11.7))
		var p := origin+Vector2(cos(a),sin(a))*torn
		p = p.clamp(Vector2.ZERO,size)
		points.append(p)
		uv.append(p/size)
	game.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,other)
	var tint := COLD if past else GLOW
	# Only the torn edge itself: where the opening meets the end of the picture there is none.
	var inside := func(p: Vector2) -> bool: return p.x > 0. and p.x < size.x and p.y > 0. and p.y < size.y
	var first := 0
	for i in 96:
		if not inside.call(points[i]): first = i
	var run := PackedVector2Array()
	for i in 97:
		var p := points[(first+i)%96]
		if inside.call(p):
			run.append(p)
			if i < 96: continue
		if run.size() > 1:
			for k in 4: game.draw_polyline(run,Color(tint,(.6-.13*k)*(1.-t*.6)),2.5+k*7.,true)
		run = PackedVector2Array()
	game.draw_rect(game.layout.view(),Color(tint,.12*sin(PI*minf(1.,shift/SHIFT))))

func paint_choice(game):
	var ui: Node2D = game.ui
	ui.draw_rect(Rect2(0,0,1860,846),Color("050713e8"))
	var from := Rect2(928,458,144,184)
	const ZOOM := 3.45
	var to := Rect2(Vector2(930.-from.size.x*ZOOM*.5,86),from.size*ZOOM)
	ui.draw_rect(to.grow(10.),Color("0a0c13"))
	ui.draw_texture_rect_region(BEFORE,to,from)
	ui.draw_rect(to.grow(6.),Color("44506c"),false,4.)
	for i in 3:
		var x: float = to.position.x+(956.+i*44.-928.)*ZOOM
		if burnt.has(VALVES[i]):
			ui.draw_rect(Rect2(x-60,122,120,290),Color("2b251f"))
			continue
		var on := beat(VALVES[i])
		var heart := Vector2(x,to.position.y+(546.-458.)*ZOOM)
		for k in 5: ui.draw_circle(heart,20.+k*6.,Color(.27,.24,.21,.42*(1.-on)))
		for k in range(8,0,-1): ui.draw_circle(heart,k*13.,Color(GLOW,.045*on))
		if i == chosen:
			ui.draw_line(Vector2(x-46,to.end.y+22),Vector2(x+46,to.end.y+22),GLOW,3.,true)
	ui.draw_string(game.prompt.face,Vector2(0,824),"← →   Сонгох          E   Авах          Esc   Буцах",HORIZONTAL_ALIGNMENT_CENTER,1860,22,game.prompt.TYPE)
