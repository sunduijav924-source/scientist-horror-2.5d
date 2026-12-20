extends Node2D

const ROOM = preload("res://hall.png")
const WALK = preload("res://walk.png")
const Wakeup = preload("res://wakeup.gd")
const TRAVELLER = preload("res://camera/actors.png")
# Source crops centred on the pivot, from the same sheet as Camera 03.
const STEPS := [Rect2(94,24,180,453), Rect2(790,40,338,437), Rect2(1187,42,252,435)]
const START_X := 1010.0
const TEAM = preload("res://team.png")
# Sprite bounds, floor contact, width and badge index (row in team.png).
const BACK_ROW = [
	[Rect2(32, 88, 960, 184), Vector2(183, 732), 318.0, 0],
	[Rect2(200, 300, 732, 380), Vector2(706, 718), 248.0, 1],
	[Rect2(72, 1155, 740, 370), Vector2(1590, 735), 254.0, 4],
]
const FRONT_ROW = [
	[Rect2(82, 925, 824, 214), Vector2(449, 776), 273.0, 3],
	[Rect2(27, 720, 966, 177), Vector2(1150, 779), 331.0, 2],
]
const TEAM_MEMBERS = BACK_ROW + FRONT_ROW
const AMBER = Color("ffcd86")
const PALE = Color("e0e9f4")
# The aperture lights the room. The stone is a separate interaction target.
const MACHINE_LIGHT = Vector2(1194,480)
const LIGHT_RADIUS = 680.0
const STONE = Vector2(1278,555)
const METER = Vector2(355,505)
const MONITOR = Vector2(184,536)
const NOTE_POSITION := Vector2(1512,395)
const CEILING = Vector2(502, 84)
const BODY_HEIGHT = 315.0
const FLOOR_Y = 742
const SPEED = 235.0
enum {SCAN, CHECK, RETURN, EXIT, END}
# Optional editor preview only. The opening must not reveal the recording.
@export var preview_camera := false
var intro: Wakeup
var prompt := preload("res://action_prompt.gd").new()
var phase := SCAN
var x := START_X
var facing := 1
var frame := 0
var elapsed := 0.0
var distance := 0.0
var pulse := 0.0
var hint := 0.0
var font: Font
var lighting := ShaderMaterial.new()
var audio := AudioStreamPlayer.new()
var badge := preload("res://badge_view.gd").new()
var note := preload("res://note_view.gd").new()
var door := preload("res://security_door.gd").new()
var recording: Node2D

func _ready():
	font = ThemeDB.fallback_font
	var background := Sprite2D.new()
	background.texture = ROOM
	background.centered = false
	background.show_behind_parent = true
	lighting.shader = preload("res://shadows.gdshader")
	lighting.set_shader_parameter("machine", MACHINE_LIGHT)
	lighting.set_shader_parameter("ceiling", CEILING)
	background.material = lighting
	add_child(background)
	add_child(door)
	# Fixed to the wall, behind the actor and clear of the swinging door.
	var paper := Sprite2D.new()
	paper.texture = note.SHEET
	paper.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.position = NOTE_POSITION
	paper.scale = Vector2.ONE * (90.0 / note.SHEET.get_width())
	paper.rotation = note.ANGLE
	paper.modulate = Color("b8b6b3")
	paper.show_behind_parent = true
	add_child(paper)
	add_child(audio)
	add_child(prompt)
	add_child(badge)
	add_child(note)
	badge.dismissed.connect(queue_redraw)
	badge.scanned.connect(scan_badge)
	reset()

func tone(hz: float):
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(44100)
	for i in 22050:
		var t := i / 22050.0
		var wave := sin(TAU*hz*t) + 0.35*sin(TAU*hz*1.5*t)
		samples.encode_s16(i*2, int(5300*wave*minf(t*100,1)*exp(-6*t)))
	clip.data = samples
	audio.stream = clip
	audio.play()

func reset():
	close_recording()
	note.hide()
	door.reset()
	badge.close()
	badge.collected.clear()
	phase = SCAN
	intro = Wakeup.new()
	prompt.hide()
	elapsed = 0
	x = START_X
	facing = 1
	distance = 0
	frame = 0
	pulse = 0
	hint = 0
	audio.stop()
	queue_redraw()

func target() -> Vector2:
	if phase == EXIT:
		return Vector2(1700,530) if door.state == door.OPEN else Vector2(door.READER_X,501)
	return METER if phase == CHECK else STONE

func nearby() -> bool:
	if phase == EXIT:
		return x >= 1610 if door.state == door.OPEN else door.in_range(x)
	return absf(x-target().x) < 160

func scan_badge(index: int):
	if door.in_range(x) and badge.collected.has(index):
		door.read_card(index)
		badge.reader.respond(door.state == door.APPROACH)
		queue_redraw()

func near_note() -> bool:
	# Leave room on the right for the fifth badge and the reader.
	return not intro and phase != END and not door.busy() \
		and x >= NOTE_POSITION.x - 108 and x <= NOTE_POSITION.x + 44

func nearby_badge() -> int:
	if intro or phase == END or door.busy():
		return -1
	for member in TEAM_MEMBERS:
		# Keep the right side of the doorway clear for the reader and exit.
		if member[3] == 4 and x >= 1630:
			continue
		if absf(x - member[1].x) < 115 and not badge.collected.has(member[3]):
			return member[3]
	return -1

func interact():
	if intro or note.visible or phase == END or door.busy():
		return
	if door.in_range(x):
		if badge.collected.is_empty():
			door.reject(true)
		else:
			badge.open_reader()
		queue_redraw()
		return
	if not nearby():
		hint = 1.5
		return
	phase += 1
	hint = 0
	pulse = 1
	tone([0,315,180,65,100][phase])
	queue_redraw()

func near_monitor() -> bool:
	return preview_camera and not intro and phase != END and absf(x-MONITOR.x)<145 and not door.busy()

func open_recording():
	if not near_monitor() or recording or badge.visible:
		return
	# Load on demand. The recording references this room's art and team list.
	recording = load("res://camera/security_camera.tscn").instantiate()
	recording.embedded = true
	recording.dismissed.connect(close_recording)
	add_child(recording)

func close_recording():
	if recording:
		recording.process_mode = Node.PROCESS_MODE_DISABLED
		recording.hide()
		recording.queue_free()
		recording = null
		queue_redraw()

func _unhandled_key_input(event: InputEvent):
	if recording or badge.visible or not event.pressed or event.echo:
		return
	if note.visible:
		if event.physical_keycode == KEY_ESCAPE:
			note.hide()
			queue_redraw()
		return
	if intro and event.physical_keycode == KEY_E and intro.ready_to_rise():
		intro.rising = true
	if (intro or door.busy()) and event.physical_keycode not in [KEY_R, KEY_ESCAPE]:
		return
	match event.physical_keycode:
		KEY_C:
			open_recording()
		KEY_E:
			if near_note():
				frame = 0
				note.show()
				prompt.hide()
				queue_redraw()
				return
			var index := nearby_badge()
			if index >= 0 and phase != END:
				badge.inspect(index)
				queue_redraw()
			else:
				interact()
		KEY_SPACE: interact()
		KEY_I:
			if phase != END:
				badge.cycle()
				queue_redraw()
		KEY_R: reset()
		KEY_ESCAPE: get_tree().quit()

func _process(delta):
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	advance(int(right)-int(left), delta)

func advance(direction: int, delta: float):
	if recording or badge.visible or note.visible:
		return
	if intro:
		intro.advance(delta)
		if intro.time >= Wakeup.FINISH:
			intro = null
		queue_redraw()
		return
	elapsed += delta
	pulse = maxf(0,pulse-delta*1.4)
	hint = maxf(0,hint-delta)
	var old := x
	if door.state == door.APPROACH:
		x = move_toward(x,door.STAND_X,SPEED*delta)
	elif phase != END and not door.busy():
		x = clampf(x+direction*SPEED*delta,125,1735)
	frame = 0
	if x != old:
		facing = 1 if x > old else -1
		distance += absf(x-old)
		frame = [1,2,0,2][int(distance/42)%4]
	door.advance(x,delta)
	if door.state == door.OPENING:
		facing = 1
		frame = 0
	queue_redraw()

func caption(y: float, message: String, size: int, color: Color):
	if y < 100:
		draw_string_outline(font,Vector2(0,y),message,HORIZONTAL_ALIGNMENT_CENTER,1860,size,6,Color("090d14"))
	draw_string(font,Vector2(0,y),message,HORIZONTAL_ALIGNMENT_CENTER,1860,size,color)

func light_strength(at_x: float, source: Vector2, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(at_x - source.x))

func room_tint(at_x: float) -> Color:
	var amber := light_strength(at_x, MACHINE_LIGHT, LIGHT_RADIUS)
	var blue := light_strength(at_x, CEILING, 630.0) * (1.0 - amber * 0.8)
	return Color(0.77,0.79,0.86) + Color(0.26,0.32,0.43,0)*blue + Color(0.78,0.52,0.21,0)*amber

func draw_team(row: Array):
	for member in row:
		var region: Rect2 = member[0]
		var anchor: Vector2 = member[1]
		var width: float = member[2]
		var height := width * region.size.y / region.size.x
		var rect := Rect2(anchor - Vector2(width * 0.5, height), Vector2(width, height))
		draw_set_transform(anchor - Vector2(0, 5), 0, Vector2(width * 0.51, 9))
		draw_circle(Vector2.ZERO, 1.0, Color(0.01, 0.01, 0.02, 0.78), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(TEAM, rect, region, room_tint(anchor.x))

func draw_monitor(beat: float):
	# Fit the feed into the old CRT painted on the left workbench.
	var glass := PackedVector2Array([Vector2(146,504), Vector2(218,510),
		Vector2(221,566), Vector2(151,568)])
	var uv := PackedVector2Array([Vector2(.39,.16), Vector2(.79,.16),
		Vector2(.79,.87), Vector2(.39,.87)])
	draw_polygon(glass,PackedColorArray([Color(.44,.69,.75)]),uv,ROOM)
	for row in range(512,566,4):
		draw_line(Vector2(151,row),Vector2(219,row),Color("061119a1"),1.6)
	draw_circle(Vector2(213,518),2.5,Color("e45a42"))
	draw_circle(MONITOR,45,Color(.34,.64,.72,.045+.03*beat))

func draw_first():
	# №1 is unconscious, separate from the five searchable badges.
	var centre := Vector2(462,707)
	var size := Wakeup.FIRST.size * .50
	draw_set_transform(centre - Vector2(0,4),0,Vector2(134,8))
	draw_circle(Vector2.ZERO,1,Color("050610c2"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(Wakeup.SHEET,Rect2(centre-Vector2(size.x*.5,size.y),size),Wakeup.FIRST,room_tint(centre.x))

func _draw():
	var feet := Vector2(round(x), FLOOR_Y)
	var sheet: Texture2D = TRAVELLER
	var crop: Rect2 = STEPS[frame]
	var size := crop.size * (BODY_HEIGHT / crop.size.y)
	if intro:
		var pose := intro.pose()
		sheet = pose[4]
		crop = pose[1]
		feet.x += pose[2]
		size = crop.size * float(pose[3])
	var uv := crop.position / sheet.get_size()
	var span := crop.size / sheet.get_size()
	lighting.set_shader_parameter("poses", sheet)
	var warm := light_strength(feet.x, MACHINE_LIGHT, LIGHT_RADIUS)
	var cool := light_strength(feet.x, CEILING, 630.0) * (1.0 - warm * 0.8)
	lighting.set_shader_parameter("feet", feet)
	lighting.set_shader_parameter("body_size", size)
	lighting.set_shader_parameter("atlas_rect", Vector4(uv.x, uv.y, span.x, span.y))
	lighting.set_shader_parameter("facing", float(facing))
	lighting.set_shader_parameter("warm_strength", warm)
	lighting.set_shader_parameter("cool_strength", cool)
	lighting.set_shader_parameter("flash", pulse)
	var point := target()
	var beat := 0.5+0.5*sin(elapsed*3.6)
	draw_monitor(beat)
	if not intro and phase < EXIT:
		for i in range(10,0,-1):
			draw_circle(point, i*7.0,Color(AMBER,0.022+0.016*beat))
		if phase == CHECK:
			draw_circle(METER,6,AMBER)
	draw_first()
	draw_team(BACK_ROW)
	draw_set_transform(feet,0,Vector2(facing,1))
	draw_texture_rect_region(sheet,Rect2(Vector2(-size.x/2,-size.y),size),crop,room_tint(feet.x))
	draw_set_transform(Vector2.ZERO)
	draw_team(FRONT_ROW)
	if intro:
		if intro.ready_to_rise():
			prompt.show_at(feet + Vector2(-78,-99),"Босох")
		elif intro.time >= 2.48 and intro.time < 3.84:
			prompt.show_at(feet + Vector2(54,-224),"Цэнэг дууссан","")
		else:
			prompt.hide()
		if intro.light_time < Wakeup.REVEAL:
			draw_rect(Rect2(0,0,1860,846),Color(Color.BLACK,intro.darkness()))
		return
	if badge.visible or recording or note.visible or phase == END or door.busy():
		prompt.hide()
	if badge.visible or recording or note.visible:
		return
	if phase == END:
		draw_rect(Rect2(0,0,1860,846),Color(0.01,0.02,0.05,0.8))
		caption(365,"Хаалганы цаана хэн нэгэн байна.",43,PALE)
		caption(428,"Машин 20 жилийн дараахаас дохио хүлээн авлаа.",29,AMBER)
		caption(535,"R   Дахин эхлэх         Esc   Гарах",24,PALE)
	elif not door.busy():
		draw_interaction(feet + Vector2(0,-209))
	if pulse > 0:
		draw_rect(Rect2(0,0,1860,846),Color(0.66,0.8,1,pulse*0.12))

func draw_interaction(chest: Vector2):
	# Match the E priority in _unhandled_key_input. Space remains a shortcut
	# for the reader or objective if a badge is also within reach.
	if near_note():
		prompt.show_at(chest,"Унших")
	elif nearby_badge() >= 0:
		prompt.show_at(chest,"Үзэх")
	elif door.in_range(x):
		prompt.show_at(chest,"Ашиглах")
	elif nearby():
		prompt.show_at(chest,["Шалгах","Унших","Сонсох","Гарах"][phase])
	elif near_monitor():
		prompt.show_at(chest,"Үзэх","C")
	else:
		prompt.hide()
	if door.feedback > 0 and door.state == door.LOCKED:
		caption(65,door.message,25,PALE)
	elif hint > 0 or Input.is_physical_key_pressed(KEY_TAB):
		var exit_task := "Хаалгаар гар" if door.state == door.OPEN else "Уншигчид картаа уншуул"
		caption(65,["Чулууг шалга","Хэмжигчийн заалтыг унш","Машин руу буцаж дохиог сонс",exit_task][phase],27,PALE)
