extends Node2D
## One clock drives the bridge, the traveller's pursuer and the camera.
## №1 has just picked up the pistol. Meanwhile the older man climbs back to the hall, so the
## player walks him to the door he will be shot at (Claude, 2026-12-24). game.character stays 1.
const LENGTH := 5.*PERIOD
const AFTER = preload("after.png")
const BEFORE = preload("before.png")
const STOPS := [110.,384.,612.,866.]
const THIRD := 2
const PERIOD := 4.
const CROSS := 1.05
const GOLD := Color("e3b156")
const SCREEN := Rect2(0,0,1860,846)
var figure := preload("figure.gd").new()
var stop := 0
var past := false
var clock := 0.
var walking := 0.
var facing := 1
var flash := 0.
var warning := 0.
var fade := 0.

func _ready():
	hide()
	var exposure := ColorRect.new()
	exposure.size = SCREEN.size
	exposure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = preload("exposure.gdshader")
	exposure.material = ink
	add_child(exposure)

func open():
	stop = 0
	past = false
	facing = 1
	clock = 0.
	walking = 0.
	flash = 0.
	warning = 0.
	fade = 1.
	show()
	var game = get_parent()
	game.tasks.queue_redraw()
	game.subtitle.clear()
	queue_redraw()

func close():
	## Back to №1 in the hall. The steps he hears are the ones just played.
	var game = get_parent()
	hide()
	game.tasks.queue_redraw()
	game.subtitle.say("Хаалганы цаана алхаа сонсогдлоо.",4.5)
	game.hint = 2.
	game.queue_redraw()

func key(code: Key):
	if walking > 0.: return
	if code == KEY_T and stop != THIRD:
		past = not past
		flash = 1.
	elif code == KEY_E and stop == 3 and not past:
		close()
		return
	elif code in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:
		var direction := 1 if code in [KEY_D,KEY_RIGHT] else -1
		var target := stop + direction
		if target < 0 or target >= STOPS.size(): return
		# Only II–III is passable after the accident. Lock time mid-step.
		if past == (mini(stop,target) != 1):
			facing = direction
			walking = CROSS
		else:
			warning = .7
	queue_redraw()

func advance(delta: float):
	flash = maxf(0.,flash-delta*6.)
	warning = maxf(0.,warning-delta)
	fade = maxf(0.,fade-delta*1.1)
	if walking > 0.:
		walking = maxf(0.,walking-delta)
		if walking == 0.:
			stop += facing
			if stop == THIRD: past = false
			clock = 0.
			facing = 1
	elif stop == THIRD:
		var beat := int(clock/PERIOD)
		clock += delta
		if clock >= LENGTH:
			# He was reached. The climb starts again from the bottom.
			open()
			get_parent().scare.start(false)
			return
		var next := int(clock/PERIOD)
		if next != beat:
			past = next % 2 == 1
			flash = 1.
	queue_redraw()

func camera(t:float) -> Transform2D:
	var zoom := 1.015+.11*smoothstep(0.,4.,t)+.22*smoothstep(3.96,7.8,t)+.18*smoothstep(8.,11.9,t)+.26*smoothstep(12.,15.94,t)+.29*smoothstep(16.,19.1,t)
	var cx := 500.+196.*smoothstep(0.,5.4,t)-34.*smoothstep(6.7,9.7,t)-125.*smoothstep(10.8,13.6,t)+9.*smoothstep(15.94,18.3,t)
	var cy := 283.-24.*smoothstep(0.,5.8,t)+10.*smoothstep(7.2,10.,t)+18.*smoothstep(10.,14.,t)
	var center := Vector2(minf(cx,1000.-500./zoom),cy)
	var scale_factor := 1.504*zoom
	return Transform2D(0.,Vector2.ONE*scale_factor,0.,SCREEN.get_center()-center*scale_factor)

func pursuer(t:float):
	var beat := int(t/PERIOD)
	if beat == 0: return
	var at: Vector2
	match beat:
		1: at = Vector2(839.-27.*smoothstep(4.67,6.7,t),164)
		2: at = Vector2(698.-18.*smoothstep(8.4,10.1,t),245)
		3: at = Vector2(472,378)
		4: at = Vector2(428.+26.*smoothstep(16.22,17.08,t),378)
	var size: float = [0.,.267,.364,.476,.663][beat]
	var light: float = [0.,.83,1.12,1.12,1.29][beat]
	if beat >= 3: figure.paint(self,t,at,size,light,true)
	figure.paint(self,t,at,size,light,false)
	# Foreground rails overlap the distant figure.
	if beat == 1:
		draw_line(Vector2(778,136),Vector2(848,132),Color("0b0c10"),4)
		draw_rect(Rect2(797,134,3,29),Color("0b0c10"))
		draw_rect(Rect2(842,132,4,31),Color("0b0c10"))
	elif beat == 2:
		draw_polyline(PackedVector2Array([Vector2(629,215),Vector2(678,215),Vector2(704,200)]),Color("070910"),4)
		draw_rect(Rect2(682,216,3,28),Color("070910"))

func label_at(at:Vector2,message:String,color:Color,size:int):
	draw_string(ThemeDB.fallback_font,at,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw():
	var game = get_parent()
	var u := 1.-walking/CROSS
	var px: float = STOPS[stop]
	var wide := Transform2D(0.,Vector2.ONE*1.86,0.,Vector2(0,-103))
	var view := camera(clock) if stop == THIRD else wide
	draw_rect(SCREEN,Color("020308"))
	if walking > 0.:
		px = lerpf(px,STOPS[stop+facing],u)
		var destination := camera(0.) if stop+facing == THIRD else wide
		view = view.interpolate_with(destination,smoothstep(0.,.82,u))
	draw_set_transform_matrix(view)
	draw_texture_rect(BEFORE if past else AFTER,Rect2(0,0,1000,567),false)
	var remaining := 1.-fmod(clock,PERIOD)/PERIOD
	draw_line(Vector2(420,126),Vector2(420,126)+Vector2.UP.rotated(TAU*remaining)*15.,Color("211d17"),1.6)
	if stop == THIRD:
		pursuer(clock)
		draw_rect(Rect2(567,428,90*remaining,4),GOLD)
	var frame: int = [2,1,2,0][int(12*u)%4] if walking > 0. else 0
	var crop: Rect2 = game.STEPS[frame]
	var size := crop.size*(199./crop.size.y)
	draw_set_transform_matrix(view*Transform2D(0.,Vector2(facing,1),0.,Vector2(px,379)))
	draw_rect(Rect2(-37,-1,74,3),Color("030509"))
	draw_texture_rect_region(game.TRAVELLER,Rect2(-size*Vector2(.5,1),size),crop)
	draw_set_transform_matrix(view)
	if walking == 0. and clock < 15.85:
		var hint := "T   Үе солих" if past == (stop == 1) else "D   Алхах"
		if stop == THIRD: hint = "D   Алхах" if past else "%d   секунд" % ceili(remaining*PERIOD)
		if stop == 3: hint = "T   Үе солих" if past else "E   Шат буулгах"
		var left := px+39. if stop != 3 else px-178.
		draw_rect(Rect2(left,278,135,24),Color("0a0b11dc"))
		draw_rect(Rect2(left,278,24,24),GOLD if warning <= 0. else Color("c96e52"))
		label_at(Vector2(left+7,295),hint[0],Color("121217"),14)
		label_at(Vector2(left+31,295),hint.substr(4),Color("ebe5d5"),13)
	draw_set_transform(Vector2.ZERO)
	label_at(Vector2(239,66),"ОСЛЫН ӨМНӨ" if past else "ОСЛЫН ДАРАА",GOLD if past else Color("bac3cf"),25)
	if stop < 2: label_at(Vector2(239,789),"Энэ хооронд. Танхимд буцах өөр зам",Color("bac3cf"),24)
	elif stop == THIRD: label_at(Vector2(239,789),"Тэр ирж байна. Үе солигдохыг хүлээгээд гар",Color("bac3cf"),24)
	draw_rect(SCREEN,Color("020308",maxf(.69*flash,smoothstep(19.05,19.7,clock)*(1.-u if walking > 0. else 1.))))
	if fade > 0.: draw_rect(SCREEN,Color("020308",fade))
