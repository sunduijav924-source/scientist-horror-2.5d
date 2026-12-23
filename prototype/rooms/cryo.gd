extends RefCounted
## The cold room (Claude, 2026-12-24). The brake of the goods lift lets go only when its two
## lines carry the same cold: four measures and four. There is one full vessel of eight, and
## empty ones of five and three, and nothing else to measure with.
const X := [760.,1170.,1540.]
const HOLDS := [8,5,3]
const MARK := 60.
const HALF := 114.
const GAUGE := Vector2(1860,502)
const COLD := Color("9fdcff")
const AMBER := Color("ffc26a")
var level := [8,0,0]
var shown := [8.,0.,0.]
var chosen := 0
var source := -1
var open := false
var solved := false
var time := 0.
var spent := 0.
var pouring := 0.
var from := 0
var into := 0

func reset():
	level = [8,0,0]
	shown = [8.,0.,0.]
	chosen = 0
	source = -1
	open = false
	solved = false
	spent = 0.
	pouring = 0.

func finish():
	solved = true
	level = [4,4,0]
	shown = [4.,4.,0.]

func advance(game, delta: float):
	time += delta
	pouring = maxf(0.,pouring-delta)
	if open: spent += delta
	for i in 3: shown[i] = move_toward(shown[i],level[i],delta*3.4)
	if solved or level != [4,4,0] or pouring > 0. or absf(shown[1]-4.) > .01: return
	solved = true
	open = false
	game.subtitle.say("Дөрөв, дөрөв. Лифтний тоормос суларлаа.",4.)

func pour(a: int, b: int):
	var much := mini(level[a],HOLDS[b]-level[b])
	if much <= 0: return
	level[a] -= much
	level[b] += much
	from = a
	into = b
	pouring = maxf(.5,much/3.4)

func key(code: Key):
	match code:
		KEY_ESCAPE:
			if source >= 0: source = -1
			else: open = false
		KEY_LEFT, KEY_A: chosen = posmod(chosen-1,3)
		KEY_RIGHT, KEY_D: chosen = posmod(chosen+1,3)
		KEY_R:
			level = [8,0,0]
			source = -1
		KEY_E, KEY_SPACE, KEY_ENTER:
			if pouring > 0.: return
			if source < 0:
				if level[chosen] > 0: source = chosen
			else:
				if chosen != source: pour(source,chosen)
				source = -1

func input(game):
	var x: float = game.x
	if game.at_end():
		if solved: game.set_room(game.LIFT,170)
		else: game.subtitle.say("Лифтний тоормос түгжээтэй. Хоёр шугам тэнцээгүй байна.",4.)
	elif absf(x-GAUGE.x) <= 110.: game.papers.read("cold")
	elif x >= 620. and x <= 1690. and not solved:
		open = true
		source = -1
		chosen = 0
		for i in 3:
			if absf(x-X[i]) < absf(x-X[chosen]): chosen = i

func prompts(game, at: Vector2):
	if open: return
	var x: float = game.x
	if game.at_end(): game.prompt.show_at(at,"Ачааны лифт" if solved else "Түгжээтэй")
	elif absf(x-GAUGE.x) <= 110.: game.show_item_hint(GAUGE,"Заавар унших")
	elif x >= 620. and x <= 1690. and not solved: game.prompt.show_at(at,"Шингэн юүлэх")

func paint_room(game):
	game.layout.paint(game)
	var bed: float = game.room_floor-54.
	for i in 3:
		var tall: float = shown[i]*MARK
		if tall > 1.:
			var top := bed-tall
			game.draw_rect(Rect2(X[i]-HALF,top,HALF*2.,tall),Color(.30,.62,.86,.40))
			for k in 5: game.draw_rect(Rect2(X[i]-HALF,top,HALF*2.,minf(tall,10.+k*16.)),Color(.55,.86,1.,.055))
			var wave := PackedVector2Array()
			for k in 25: wave.append(Vector2(X[i]-HALF+k*HALF/12.,top+sin(k*.8+time*2.4)*(1.4+4.*float(pouring > 0. and i in [from,into]))))
			game.draw_polyline(wave,Color(.80,.95,1.,.85),3.,true)
			for k in 9:
				var rise := fposmod(k*.37+time*(.10+.02*(k%3)),1.)
				game.draw_circle(Vector2(X[i]-90.+k*22.+sin(time+k)*6.,bed-rise*tall),2.+k%3,Color(.8,.95,1.,.35*(1.-rise)))
		for k in range(8,0,-1): game.draw_circle(Vector2(X[i],bed-tall*.5),k*30.,Color(COLD,.008*minf(1.,shown[i]*.4)))
		# Cold runs down the glass and along the floor.
		for k in 7:
			var drift := fposmod(time*14.+k*61.+i*37.,330.)
			game.draw_circle(Vector2(X[i]-165.+drift,game.room_floor-6.-sin(drift*.02)*8.),15.+k*2.,Color(.72,.86,1.,.035*sin(PI*drift/330.)))
	if pouring > 0.:
		var y := 150.
		var line := PackedVector2Array([Vector2(X[from],bed-HOLDS[from]*MARK-60.),Vector2(X[from],y),Vector2(X[into],y),Vector2(X[into],bed-HOLDS[into]*MARK-20.)])
		game.draw_polyline(line,Color(COLD,.30),13.,true)
		game.draw_polyline(line,Color(COLD,.85),4.,true)
		game.draw_line(Vector2(X[into],bed-HOLDS[into]*MARK),Vector2(X[into],bed-shown[into]*MARK),Color(COLD,.7),7.,true)
	for side in 2:
		var hand := Vector2(1814.+side*92.,502.)
		var turn: float = lerpf(-2.2,2.2,clampf(shown[side]/8.,0.,1.))
		game.draw_circle(hand,27.,Color("86826f"),true,-1.,true)
		game.draw_line(hand,hand+Vector2(sin(turn),-cos(turn))*24.,Color("aa3c2e"),4.,true)
		game.draw_circle(hand,4.,Color("05070c"))
	var tint := Color("5fd08a") if solved else Color("d9463c")
	for k in range(7,0,-1): game.draw_circle(Vector2(2450,322),k*6.,Color(tint,.03))
	game.draw_circle(Vector2(2450,322),4.5,tint)
	if not open: return
	for i in 3:
		var top: float = bed-HOLDS[i]*MARK
		if i == source:
			game.draw_rect(Rect2(X[i]-HALF-12.,top-12.,HALF*2.+24.,HOLDS[i]*MARK+24.),Color(AMBER,.9),false,4.)
		if i == chosen:
			game.draw_line(Vector2(X[i]-60.,game.room_floor+18.),Vector2(X[i]+60.,game.room_floor+18.),AMBER,4.,true)
		game.draw_string_outline(game.prompt.face,Vector2(X[i]-60.,bed-16.),"%d / %d" % [level[i],HOLDS[i]],HORIZONTAL_ALIGNMENT_CENTER,120,30,7,Color("070a10"))
		game.draw_string(game.prompt.face,Vector2(X[i]-60.,bed-16.),"%d / %d" % [level[i],HOLDS[i]],HORIZONTAL_ALIGNMENT_CENTER,120,30,AMBER if i == chosen else game.prompt.TYPE)

func paint_keys(game):
	var ui: Node2D = game.ui
	var say := "Аль саваас юүлэх вэ?" if source < 0 else "Аль сав руу юүлэх вэ?"
	if spent > 80. and source < 0: say = "5-ын савыг дүүргээд 3-ынх руу юүлбэл 2 үлдэнэ."
	ui.draw_string_outline(game.prompt.face,Vector2(0,60),say,HORIZONTAL_ALIGNMENT_CENTER,1860,25,6,Color("070a10"))
	ui.draw_string(game.prompt.face,Vector2(0,60),say,HORIZONTAL_ALIGNMENT_CENTER,1860,25,game.prompt.TYPE)
	ui.draw_string(game.prompt.face,Vector2(0,824),"← →   Сонгох          E   Юүлэх          R   Эхнээс          Esc   Буцах",HORIZONTAL_ALIGNMENT_CENTER,1860,22,game.prompt.TYPE)
