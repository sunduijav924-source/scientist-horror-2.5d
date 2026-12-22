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
const MACHINE_LIGHT = Vector2(1194,480)
const LIGHT_RADIUS = 680.0
const MONITOR = Vector2(184,536)
const NOTE_POSITION := Vector2(1512,395)
# Glass flask on the left workbench (Claude's coded draft, edited in Krita).
# tools/export_flask.sh refreshes flask.png from the newest flask-vN.kra.
const FLASK = preload("res://flask.png")
const FLASK_BASE := Vector2(420,606)  # bottom centre of the glass on the desk top
const FLASK_HEIGHT := 85.0
const FLASK_FOOT := 0.84  # glass bottom as a share of the image height (shadow hangs below)
const Glass = preload("res://thrown_flask.gd")
var glass := Glass.new()
const CEILING = Vector2(502, 84)
const BODY_HEIGHT = 315.0
const FLOOR_Y = 742
const SPEED = 235.0

const EXIT_X := 1610.0
enum {EXIT, STAIRS, WARD, CAUGHT, END, WORKSHOP, CONTROL}
const ControlRoom = preload("res://camera/control_room.gd")
var monitor_zoom := 0.
# Workshop after the ward (Claude): charge the phone at the desk, read a note,
# then the barred right door ends the №2 part. Timing and controls are trial values.
const WORKSHOP_ROOM = preload("res://workshop/room.png")
const CHARGER_X := 1100.0
const CHARGE_TIME := 3.0
const LOCK_X := 1610.0
# №1 continues after №2 unlocks the workshop door (Claude). Pockets do not carry
# over: badges and the flask №2 took are gone for №1. The open hall door stays open.
const WakeupFirst = preload("res://wakeup_first/wakeup_first.gd")
const FIRST_STEPS := [Rect2(0,17,543,687),Rect2(543,17,543,687),Rect2(1086,17,543,687),Rect2(1629,17,543,687)]
const Pistol = preload("res://inventory/pistol.gd")
const PISTOL_POS := Vector2(926,752)
const HOLD := preload("res://inventory/hold.png")
# Cumulative boundaries at 24 fps in hold-v1.mp4. Pose 5 stays up.
const DRAW_TICKS := [17, 23, 27, 36, 41]
enum Gun { HIDDEN, ON_FLOOR, COLLECTED, EQUIPPED }
var entry := preload("res://hall_entry.gd").new()
var draw_time := 0.
var gun_state := Gun.HIDDEN
var character := 2
var taken_by_second: Array[int] = []
var hall_flask_taken := false
var depth := 0.0  # №1 rises 35 px behind the walking line and steps forward
var phone := preload("res://workshop/phone_view.gd").new()
# Old computers in creature-free rooms (Claude). S saves by hand. Caught → E loads.
const SaveGame = preload("res://save_game.gd")
const TERMINALS := {EXIT: 184.0, WORKSHOP: 900.0}
var save_path := "user://save.json"
var save_exists := false
var saved_flash := 0.0
var save_prompt := preload("res://action_prompt.gd").new()
var charge_time := 0.0
var charging := false
var encounter := preload("res://ward/encounter.gd").new()
var hiding := false
var hall_layers: Array[CanvasItem] = []
# Optional editor preview only. The opening must not reveal the recording.
@export var preview_camera := false
var intro: Wakeup
var prompt := preload("res://action_prompt.gd").new()
var throw_prompt := preload("res://action_prompt.gd").new()
var phase := EXIT
var x := START_X
var facing := 1
var frame := 0
var walking := false
var elapsed := 0.0
var distance := 0.0
var entered_at_distance := 0.0
const BADGE_POINTS := [Vector2(112,717), Vector2(790,653), Vector2(1198,752), Vector2(386,748), Vector2(1538,682)]
var pulse := 0.0
var hint := 0.0
var font: Font
var lighting := ShaderMaterial.new()
var audio := AudioStreamPlayer.new()
var inventory := preload("res://inventory/inventory.gd").new()
var note_read := false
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
	hall_layers = [background,door,paper]
	add_child(encounter)
	glass.shattered.connect(func(at:Vector2):
		if phase == WARD: encounter.hear(at))
	add_child(audio)
	add_child(prompt)
	add_child(throw_prompt)
	add_child(save_prompt)
	save_exists = FileAccess.file_exists(save_path)
	add_child(inventory)
	add_child(badge)
	add_child(note)
	add_child(phone)
	phone.closed.connect(queue_redraw)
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
	entry.time = 0.
	gun_state = Gun.HIDDEN
	note_read = false
	character = 2
	taken_by_second.clear()
	hall_flask_taken = false
	depth = 0.
	walking = false
	glass.state = Glass.DESK
	glass.time = 0
	close_recording()
	note.hide()
	reset_workshop()
	door.reset()
	badge.close()
	badge.collected.clear()
	set_room(EXIT,START_X)
	intro = Wakeup.new()
	prompt.hide()
	elapsed = 0
	x = START_X
	facing = 1
	distance = 0
	entered_at_distance = 0.
	frame = 0
	pulse = 0
	hint = 0
	audio.stop()
	queue_redraw()

func begin_first(from_second := true):
	entry.time = 0.
	gun_state = Gun.HIDDEN
	if from_second:
		for index in badge.collected:
			if not taken_by_second.has(index):
				taken_by_second.append(index)
		if glass.state != Glass.DESK:
			hall_flask_taken = true
	character = 1
	note_read = false
	badge.close()
	badge.collected.clear()
	# №1 does not carry a flask yet. Hide any glass left from №2's throw.
	glass.state = Glass.BROKEN
	glass.time = 99.
	phone.hide()
	charging = false
	note.hide()
	set_room(EXIT,WakeupFirst.LIE.x)
	intro = WakeupFirst.new()
	depth = WakeupFirst.LIE.y - FLOOR_Y
	facing = 1

func restart():
	if character == 1:
		begin_first(false)
	else:
		reset()

func near_terminal() -> bool:
	return not intro and not charging and TERMINALS.has(phase) and absf(x-TERMINALS[phase]) < 110

func save_game() -> bool:
	if not near_terminal() or glass.state in [Glass.WINDUP, Glass.FLIGHT]:
		return false
	if not SaveGame.write(save_path, SaveGame.snapshot(self)):
		return false
	save_exists = true
	saved_flash = 2.
	queue_redraw()
	return true

func load_game() -> bool:
	var data := SaveGame.read(save_path)
	if data.is_empty():
		return false
	SaveGame.apply(self, data)
	queue_redraw()
	return true

func reset_workshop():
	phone.hide()
	phone.read.clear()
	charge_time = 0.
	charging = false

func charged() -> bool:
	return charge_time >= CHARGE_TIME

func near_charger() -> bool:
	return absf(x-CHARGER_X) < 110

func nearby() -> bool:
	return phase == EXIT and door.state == door.OPEN and x >= EXIT_X

func near_flask() -> bool:
	return character == 2 and glass.state == Glass.DESK and absf(x-FLASK_BASE.x) <= 90

func scan_badge(index: int):
	if door.in_range(x) and badge.collected.has(index):
		door.read_card(index)
		badge.reader.respond(door.state == door.APPROACH)
		queue_redraw()

func drawing_gun() -> bool:
	return gun_state == Gun.EQUIPPED and draw_time < DRAW_TICKS.back()/24.

func entering_hall() -> bool:
	return phase == EXIT and character == 1 and gun_state == Gun.EQUIPPED and not drawing_gun() and not entry.finished()

func gun_pose() -> int:
	if walking: return 5 + frame
	for i in DRAW_TICKS.size():
		if draw_time * 24. < DRAW_TICKS[i]: return i
	return 5

func toggle_gun():
	if character != 1 or gun_state not in [Gun.COLLECTED, Gun.EQUIPPED]: return
	inventory.hide()
	gun_state = Gun.EQUIPPED if gun_state == Gun.COLLECTED else Gun.COLLECTED
	draw_time = 0.
	if phase == EXIT and not entry.finished(): facing = 1
	walking = false
	frame = 0
	hint = 0.
	queue_redraw()

func near_pistol() -> bool:
	return phase == EXIT and character == 1 and gun_state == Gun.ON_FLOOR and absf(x-PISTOL_POS.x) <= 92.

func near_note() -> bool:
	# Leave room on the right for the fifth badge and the reader.
	return not intro and phase == EXIT and not door.busy() \
		and x >= NOTE_POSITION.x - 108 and x <= NOTE_POSITION.x + 44

func nearby_badge() -> int:
	if intro or phase != EXIT or door.busy():
		return -1
	for member in TEAM_MEMBERS:
		# Keep the right side of the doorway clear for the reader and exit.
		if member[3] == 4 and x >= 1630:
			continue
		if absf(x - member[1].x) < 115 and not badge.collected.has(member[3]) \
				and not taken_by_second.has(member[3]):
			return member[3]
	return -1

func interact():
	if intro or note.visible or phase != EXIT or door.busy() or glass.state == Glass.FLIGHT:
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
	set_room(STAIRS,500)

func set_room(next:int, spawn:float):
	inventory.hide()
	entered_at_distance = distance
	phase = next
	for layer in hall_layers:
		layer.visible = phase == EXIT
	encounter.visible = phase in [STAIRS,WARD]
	if phase in [STAIRS,WARD]:
		encounter.restart(phase == STAIRS)
	encounter.clock = 0.  # time in this room, also drives the first caption
	if phase == WARD:
		if glass.state != Glass.HELD:
			glass.state = Glass.DESK
		glass.time = 0.
	x = spawn
	hiding = false
	facing = 1
	frame = 0
	walking = false
	hint = 0.
	prompt.hide()
	throw_prompt.hide()
	queue_redraw()

func passage_input(key:Key):
	if key == KEY_ESCAPE:
		get_tree().quit()
	elif phase == CAUGHT and key == KEY_E:
		if not load_game():
			restart()
	elif phase == WORKSHOP:
		if key == KEY_S:
			save_game()
		elif key == KEY_R:
			reset_workshop()
			set_room(WORKSHOP,245)
		elif key in [KEY_E,KEY_SPACE] and not charging:
			if near_charger():
				if charged(): phone.open()
				else: charging = true
			elif x >= LOCK_X and not phone.read.is_empty():
				begin_first()
	elif key == KEY_R:
		if phase in [WARD,CAUGHT]:
			set_room(WARD,245)
		else:
			restart()
	elif phase == STAIRS and key in [KEY_E,KEY_SPACE]:
		if x >= 1590:
			if character == 1:
				set_room(CONTROL,ControlRoom.DOOR_X)
			else:
				set_room(WARD,245)
		elif absf(x-500) < 100:
			set_room(EXIT,1690)
			facing = -1
	elif phase == CONTROL and key == KEY_E:
		if near_monitor():
			open_recording()
		elif absf(x-ControlRoom.DOOR_X) < 110:
			set_room(STAIRS,1680)
			facing = -1
	elif phase == WARD and not glass.throwing():
		if key == KEY_S and x <= 360:
			hiding = not hiding
			x = 245
			facing = -1 if hiding else 1
			walking = false
			frame = 0
		elif key == KEY_G:
			glass.launch(Vector2(x,encounter.GROUND),facing,ROOM.get_width())
		elif key in [KEY_E,KEY_SPACE]:
			if x >= 1610:
				set_room(WORKSHOP,245)
			elif x <= 360 and glass.state == Glass.DESK:
				glass.state = Glass.HELD
	queue_redraw()

func draw_passage(feet:Vector2):
	prompt.hide()
	var at := feet-Vector2(0,209)
	if phase == CAUGHT or phase == END:
		draw_rect(Rect2(0,0,1860,846),Color("050713c9"))
		if phase == CAUGHT:
			caption(385,"Баригдлаа",42,PALE)
			caption(460,"E   Сүүлд хадгалсан цэгээс эхлэх" if save_exists else "E   Эхнээс нь эхлэх",26,AMBER)
		else:
			caption(385,"Буцах зам нээгдэж байна.",40,PALE)
			caption(460,"R   Дахин эхлэх",26,AMBER)
	elif phase == STAIRS:
		if x >= 1590: prompt.show_at(at,"Хяналтын өрөө" if character == 1 else "Ажиглалтын тасаг")
		elif absf(x-500) < 100: prompt.show_at(at,"Буцах")
		if gun_state == Gun.ON_FLOOR and (encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB)):
			caption(65,"Зүүн хаалгаар танхимд буц",25,PALE)
		elif encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB):
			caption(65,"Шатны хонгил     ·     " + ("Баруун талын гэрэлтэй хаалга руу яв" if character == 2
				else "Баруун хаалгаар хяналтын өрөөнд ор"),25,PALE)
	elif phase == CONTROL:
		if recording: return
		if near_monitor():
			prompt.show_at(at-Vector2(0,147),"Камер 03 үзэх")
		elif absf(x-ControlRoom.DOOR_X) < 110:
			prompt.show_at(at,"Шат руу буцах")
		if gun_state == Gun.ON_FLOOR and (hint > 0 or Input.is_physical_key_pressed(KEY_TAB)):
			caption(65,"Танхимд буцаж, цагийн машины дэргэдээс бууг ол",25,PALE)
		elif encounter.clock < 3. or Input.is_physical_key_pressed(KEY_TAB):
			caption(65,"Хяналтын өрөө     ·     Гэрэлтэй дэлгэцэд ойрт",25,PALE)
	elif phase == WORKSHOP:
		if phone.visible: return
		# The charger's amber lamp brightens while the phone fills up.
		var glow := 0.3 + 0.7*minf(charge_time/CHARGE_TIME,1.)
		for i in range(7,0,-1):
			draw_circle(Vector2(975,511),i*(3.+4.*glow),Color(AMBER,.03*glow))
		if charging:
			caption(65,"Цэнэглэж байна…  %d%%" % int(phone.charge*minf(charge_time/CHARGE_TIME,1.)),25,AMBER)
		elif near_charger():
			prompt.show_at(at,"Утас үзэх" if charged() else "Цэнэглэх")
		elif x >= LOCK_X and not phone.read.is_empty():
			prompt.show_at(at,"Түгжээ тайлах")
		if not charging:
			draw_terminal(at)
		var task := "Ширээн дээрх цэнэглэгчид утсаа цэнэглэ"
		if charged():
			task = "Утсандаа хадгалсан тэмдэглэлээ унш" if phone.read.is_empty() else "Баруун хаалганы түгжээг тайл"
		if not charging and (encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB) or (x >= LOCK_X and phone.read.is_empty())):
			caption(65,"Багажийн өрөө     ·     " + task,25,PALE)
	elif not glass.throwing():
		if x >= 1610:
			prompt.show_at(at,"Гарах")
		elif x <= 360:
			if glass.state == Glass.DESK:
				show_item_hint(Vector2(285,451)+flask_rect().size*.5,"Колбо авах")
			elif hiding and glass.state == Glass.HELD:
				prompt.show_at(at,"Зүүн тийш шидэх","G")
			else:
				prompt.show_at(at,"Гарч ирэх" if hiding else "Нуугдах","S")
			if hiding and (glass.state == Glass.FLIGHT or encounter.mode in [encounter.ALERT,encounter.RUSH]):
				prompt.hide()
		elif glass.state == Glass.HELD:
			prompt.show_at(at,"Шидэх","G")
		if Input.is_physical_key_pressed(KEY_TAB) or (glass.state == Glass.BROKEN and encounter.mode == encounter.PATROL):
			caption(65,"Ширээний ард нуугдаад колбо шид. Араатан өнгөртөл хүлээ.     R   Дахин оролдох",24,PALE)

func near_monitor() -> bool:
	if phase == CONTROL:
		return character == 1 and absf(x-ControlRoom.SCREEN.x) <= 185.
	return preview_camera and not intro and phase == EXIT and absf(x-MONITOR.x)<145 and not door.busy()

func open_recording():
	if not near_monitor() or recording or badge.visible:
		return
	# Load on demand. The recording references this room's art and team list.
	recording = load("res://camera/security_camera.tscn").instantiate()
	recording.embedded = true
	recording.dismissed.connect(close_recording)
	if phase == CONTROL and character == 1:
		recording.finished.connect(archive_finished)
	if phase == CONTROL:
		prompt.hide()
		frame = 0
		walking = false
		facing = 1 if x <= ControlRoom.SCREEN.x else -1
		recording.hide()
		recording.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(recording)
	queue_redraw()

func archive_finished():
	if gun_state == Gun.HIDDEN:
		gun_state = Gun.ON_FLOOR
		hint = 4.

func close_recording():
	monitor_zoom = 0.
	if recording:
		recording.process_mode = Node.PROCESS_MODE_DISABLED
		recording.hide()
		recording.queue_free()
		recording = null
		queue_redraw()

func _unhandled_key_input(event: InputEvent):
	if recording and not recording.visible and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_recording()
		return
	if drawing_gun() or entering_hall() or recording or badge.visible or not event.pressed or event.echo:
		return
	if phone.visible:
		phone.key(event.physical_keycode)
		return
	if note.visible:
		if event.physical_keycode == KEY_ESCAPE:
			note.hide()
			queue_redraw()
		return
	if inventory.visible:
		inventory.key(event.physical_keycode)
		return
	if event.physical_keycode == KEY_I:
		if not intro and not charging and not door.busy() and not glass.throwing() and phase not in [CAUGHT,END]:
			inventory.open()
			queue_redraw()
		return
	if event.physical_keycode == KEY_L and intro and not intro.rising and load_game():
		return
	if phase != EXIT:
		passage_input(event.physical_keycode)
		return
	if intro and event.physical_keycode == KEY_E and intro.ready_to_rise():
		intro.rising = true
	if (intro or door.busy() or glass.throwing()) and event.physical_keycode not in [KEY_R, KEY_ESCAPE]:
		return
	match event.physical_keycode:
		KEY_C:
			open_recording()
		KEY_G:
			if glass.state == Glass.HELD:
				frame = 0
				glass.launch(Vector2(x,FLOOR_Y),facing,ROOM.get_width())
				queue_redraw()
		KEY_E:
			if near_pistol():
				gun_state = Gun.COLLECTED
				hint = 2.
				prompt.hide()
				queue_redraw()
				return
			if near_flask():
				glass.state = Glass.HELD
				frame = 0
				walking = false
				queue_redraw()
				return
			if near_note():
				frame = 0
				note_read = true
				note.show()
				prompt.hide()
				queue_redraw()
				return
			var index := nearby_badge()
			if index >= 0:
				badge.inspect(index)
				queue_redraw()
			else:
				interact()
		KEY_SPACE: interact()
		KEY_S: save_game()
		KEY_R: restart()
		KEY_ESCAPE: get_tree().quit()

func _process(delta):
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	advance(int(right)-int(left), delta)

func advance(direction: int, delta: float):
	if recording and not recording.visible:
		monitor_zoom = minf(1., monitor_zoom + delta/ControlRoom.ZOOM_TIME)
		if monitor_zoom >= 1.:
			recording.show()
			recording.process_mode = Node.PROCESS_MODE_INHERIT
		queue_redraw()
		return
	if inventory.visible or recording or badge.visible or note.visible or phone.visible:
		return
	if drawing_gun() or entering_hall():
		elapsed += delta
		var remaining := delta
		if drawing_gun():
			draw_time += delta
			remaining = maxf(0.,draw_time-DRAW_TICKS.back()/24.)
		if entering_hall():
			entry.advance(self,remaining)
		queue_redraw()
		return
	if intro:
		intro.advance(delta)
		if intro.time >= intro.finish():
			if character == 1:
				facing = -1
			intro = null
		queue_redraw()
		return
	if phase in [CAUGHT,END]: return
	elapsed += delta
	glass.advance(delta)
	pulse = maxf(0,pulse-delta*1.4)
	saved_flash = maxf(0,saved_flash-delta)
	hint = maxf(0,hint-delta)
	var old := x
	if door.state == door.APPROACH:
		x = move_toward(x,door.STAND_X,SPEED*delta)
	elif not hiding and not charging and not door.busy() and not glass.throwing():
		x = clampf(x+direction*SPEED*delta,125,1735)
	frame = 0
	walking = x != old
	if walking:
		facing = 1 if x > old else -1
		distance += absf(x-old)
		frame = ([1,2,0,2] if character == 2 else [1,2,3,2])[int(distance/42)%4]
		depth = move_toward(depth,0.,absf(x-old)*.4)
	if phase == WARD:
		if encounter.advance(x,hiding,walking,delta):
			phase = CAUGHT
	elif phase in [STAIRS,CONTROL]:
		encounter.clock += delta
	elif phase == WORKSHOP:
		encounter.clock += delta
		if charging:
			charge_time = minf(charge_time+delta,CHARGE_TIME)
			if charged():
				charging = false
				phone.open()
	else:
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
	if phase == CONTROL:
		var glow := light_strength(at_x,ControlRoom.SCREEN,510.)
		return Color("959fbb").lerp(Color(.98,1.12,1.24),glow)
	if phase != EXIT:
		return Color("535c73") if hiding else Color("adb9d1")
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
	var screen := PackedVector2Array([Vector2(146,504), Vector2(218,510),
		Vector2(221,566), Vector2(151,568)])
	var uv := PackedVector2Array([Vector2(.39,.16), Vector2(.79,.16),
		Vector2(.79,.87), Vector2(.39,.87)])
	draw_polygon(screen,PackedColorArray([Color(.44,.69,.75)]),uv,ROOM)
	for row in range(512,566,4):
		draw_line(Vector2(151,row),Vector2(219,row),Color("061119a1"),1.6)
	draw_circle(Vector2(213,518),2.5,Color("e45a42"))
	draw_circle(MONITOR,45,Color(.34,.64,.72,.045+.03*beat))

func flask_rect() -> Rect2:
	var size := FLASK.get_size() * (FLASK_HEIGHT / FLASK.get_height())
	return Rect2(FLASK_BASE - Vector2(size.x * 0.5, size.y * FLASK_FOOT), size)

func draw_glass(at: Vector2, angle: float):
	# Crop the desk shadow off the Krita export. Rotate around the liquid.
	var size := flask_rect().size
	draw_set_transform(at,angle)
	draw_texture_rect_region(FLASK,Rect2(-size.x*.5,-size.y*.58,size.x,size.y*FLASK_FOOT),
		Rect2(0,0,FLASK.get_width(),FLASK.get_height()*FLASK_FOOT),room_tint(at.x))
	draw_set_transform(Vector2.ZERO)

func draw_first():
	# №1 is unconscious, separate from the five searchable badges.
	var centre := Vector2(462,707)
	var size := Wakeup.FIRST.size * .50
	draw_set_transform(centre - Vector2(0,4),0,Vector2(134,8))
	draw_circle(Vector2.ZERO,1,Color("050610c2"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(Wakeup.SHEET,Rect2(centre-Vector2(size.x*.5,size.y),size),Wakeup.FIRST,room_tint(centre.x))

func _draw():
	throw_prompt.hide()
	save_prompt.hide()
	var feet := Vector2(round(x), FLOOR_Y if phase in [EXIT,STAIRS] else encounter.GROUND)
	var sheet: Texture2D = TRAVELLER if character == 2 else WALK
	var crop: Rect2 = STEPS[frame] if character == 2 else FIRST_STEPS[frame]
	var size := crop.size * (BODY_HEIGHT / crop.size.y)
	var flip := 1
	if phase == EXIT:
		feet.y += depth
	if intro:
		var pose := intro.pose()
		sheet = pose[4]
		crop = pose[1]
		feet.x += pose[2]
		size = crop.size * float(pose[3])
		if pose.size() > 5:
			feet.y = pose[5]
			flip = pose[6]
	elif gun_state == Gun.EQUIPPED:
		var pose_index := gun_pose()
		sheet = HOLD
		crop = Rect2((pose_index%3)*368, floori(pose_index/3.)*460,368,460)
		size = crop.size * (BODY_HEIGHT / crop.size.y)
	elif hiding:
		sheet = Wakeup.SHEET
		crop = Wakeup.POSES[3][1]
		size = crop.size * .48
	elif glass.state == Glass.FLIGHT and glass.throwing():
		# Open palm at release. Keep the back foot planted.
		crop = Rect2(384,70,384,407)
		feet.x += 43*facing
		size = crop.size * .69
	elif glass.state == Glass.HELD and not walking:
		crop = Rect2(388,524,286,469)
		size = crop.size * (BODY_HEIGHT / crop.size.y)
	if phase == EXIT:
		var uv := crop.position / sheet.get_size()
		var span := crop.size / sheet.get_size()
		lighting.set_shader_parameter("poses", sheet)
		var warm := light_strength(feet.x, MACHINE_LIGHT, LIGHT_RADIUS)
		var cool := light_strength(feet.x, CEILING, 630.0) * (1.0 - warm * 0.8)
		lighting.set_shader_parameter("feet", feet)
		lighting.set_shader_parameter("body_size", size)
		lighting.set_shader_parameter("atlas_rect", Vector4(uv.x, uv.y, span.x, span.y))
		lighting.set_shader_parameter("facing", float(facing*flip))
		lighting.set_shader_parameter("warm_strength", warm)
		lighting.set_shader_parameter("cool_strength", cool)
		lighting.set_shader_parameter("flash", pulse)
		draw_monitor(0.5+0.5*sin(elapsed*3.6))
		if (glass.state == Glass.DESK and character == 2) or (character == 1 and not hall_flask_taken):
			draw_texture_rect(FLASK,flask_rect(),false,room_tint(FLASK_BASE.x))
		if character == 2:
			draw_first()
		draw_team(BACK_ROW)
		if character == 1: entry.paint(self)
	else:
		if phase == CONTROL:
			ControlRoom.paint(self,elapsed,monitor_zoom)
			feet.y = 720
			if recording:
				# Dissolve the foreground figure as the view moves into the CRT.
				var tint := room_tint(x)
				tint.a = 1.-smoothstep(0.,.35,monitor_zoom)
				if tint.a > 0:
					draw_set_transform(feet,0,Vector2(facing,1))
					draw_texture_rect_region(sheet,Rect2(-size*Vector2(.5,1.),size),crop,tint)
					draw_set_transform(Vector2.ZERO)
				return
		if phase == WORKSHOP or (phase == END and not encounter.visible):
			draw_texture_rect(WORKSHOP_ROOM,Rect2(0,0,1860,846),false)
		draw_set_transform(feet,0,Vector2(98,8))
		draw_circle(Vector2.ZERO,1,Color("03050ac0"))
		draw_set_transform(Vector2.ZERO)
		if phase == WARD and glass.state == Glass.DESK:
			draw_texture_rect(FLASK,Rect2(Vector2(285,451),flask_rect().size),false)
	if not hiding and glass.state in [Glass.HELD, Glass.WINDUP]:
		var grip: Vector2 = [Vector2(48,-168),Vector2(54,-161),Vector2(39,-143)][frame]
		if glass.state == Glass.WINDUP or (walking and frame == 0):
			grip = Vector2(11,-127)
		draw_glass(feet+Vector2(grip.x*facing,grip.y+25),0)
	draw_set_transform(feet,0,Vector2(facing*flip,1))
	draw_texture_rect_region(sheet,Rect2(Vector2(-size.x/2,-size.y),size),crop,room_tint(feet.x))
	draw_set_transform(Vector2.ZERO)
	if glass.state == Glass.FLIGHT:
		draw_glass(glass.position_at(glass.time),glass.direction*glass.time*8.)
	if phase == EXIT:
		draw_team(FRONT_ROW)
		if gun_state == Gun.ON_FLOOR and character == 1:
			Pistol.draw(self,PISTOL_POS,true,pow(maxf(0.,cos(elapsed*3.)),10.))
	glass.draw_break(self,feet.y)
	if inventory.visible or drawing_gun() or entering_hall():
		prompt.hide()
		return
	if phase != EXIT:
		draw_passage(feet)
		return
	if intro:
		if intro.ready_to_rise():
			prompt.show_at(Vector2(867,776),"Босох")
		elif intro.phone_check and intro.time >= 2.48 and intro.time < 3.84:
			prompt.show_at(Vector2(786,776),"Цэнэг дууссан","")
		else:
			prompt.hide()
		if intro.light_time < Wakeup.REVEAL:
			draw_rect(Rect2(0,0,1860,846),Color(Color.BLACK,intro.darkness()))
		if save_exists and not intro.rising:
			caption(805,"L   Хадгалсан цэгээс үргэлжлүүлэх",22,PALE)
		return
	if badge.visible or recording or note.visible or door.busy() or glass.throwing():
		prompt.hide()
	if badge.visible or recording or note.visible:
		return
	if not door.busy() and not glass.throwing():
		draw_interaction(feet + Vector2(0,-209))
		draw_terminal(feet + Vector2(0,-209))
		if glass.state == Glass.HELD and prompt.visible and prompt.key != "G":
			var offset := -171 if x > 200 and prompt.left > 0 else 171
			if prompt.left < 0:
				offset = -320
			throw_prompt.show_at(feet + Vector2(offset,-209),"Шидэх","G")
	if pulse > 0:
		draw_rect(Rect2(0,0,1860,846),Color(0.66,0.8,1,pulse*0.12))

func draw_terminal(chest: Vector2):
	# A second prompt above the first, so a badge at the hall monitor stays reachable.
	if saved_flash > 0:
		save_prompt.show_at(chest + Vector2(0,-52),"Хадгалагдлаа","")
	elif near_terminal():
		save_prompt.show_at(chest + Vector2(0,-52),"Хадгалах","S")

func show_item_hint(item: Vector2, action: String):
	# A character may wake or enter a room already inside a pickup zone.
	if distance - entered_at_distance < 12.:
		prompt.hide()
		return
	prompt.show_pickup(item,x,action,elapsed)

func draw_interaction(chest: Vector2):
	var badge_index := nearby_badge()
	# Match the E priority in _unhandled_key_input. Space remains a shortcut
	# for the reader or objective if a badge is also within reach.
	if near_pistol():
		show_item_hint(PISTOL_POS,"Буу авах")
	elif near_flask():
		show_item_hint(flask_rect().get_center(),"Колбо авах")
	elif near_note():
		prompt.show_at(chest,"Унших")
	elif badge_index >= 0:
		show_item_hint(BADGE_POINTS[badge_index],"Үзэх")
	elif door.in_range(x):
		prompt.show_at(chest,"Ашиглах")
	elif nearby():
		prompt.show_at(chest,"Гарах")
	elif near_monitor():
		prompt.show_at(chest,"Үзэх","C")
	elif glass.state == Glass.HELD:
		prompt.show_at(chest,"Шидэх","G")
	else:
		prompt.hide()
	if door.feedback > 0 and door.state == door.LOCKED:
		caption(65,door.message,25,PALE)
	elif hint > 0 or Input.is_physical_key_pressed(KEY_TAB):
		var task := "Хаалгаар гар" if character == 2 else "Камерын архив дээд давхарт байна. Хаалгаар гар"
		if gun_state == Gun.ON_FLOOR:
			task = "Цагийн машины зүүн талд унасан бууг ол"
		elif gun_state == Gun.EQUIPPED:
			task = "Гар буу гарт байна"
		elif gun_state == Gun.COLLECTED:
			task = "Гар бууг авлаа     ·     I   Эд зүйлс"
		elif door.state != door.OPEN:
			task = "Уншигчид картаа уншуул" if badge.collected else "Хаалга нээх үнэмлэх ол"
		caption(65,task,27,PALE)
