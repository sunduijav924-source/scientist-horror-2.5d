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
const RUN := 385.0  # Shift. Faster, and heard from much further away.
var running := false
var room_floor := 742.

const EXIT_X := 1610.0
enum {EXIT, STAIRS, WARD, CAUGHT, END, WORKSHOP, CONTROL, ESCAPE, FINALE, POWER, HOLDING, MORGUE, VENT, LIFT, REST, CANTEEN, OFFICE,
	CHRONO, CHAMBER, ECHO, ARCHIVE, CRYO}
const ControlRoom = preload("res://camera/control_room.gd")
var monitor_zoom := 0.
# Workshop after the ward (Claude): charge the phone at the desk, read a note,
# then the barred right door ends the №2 part. Timing and controls are trial values.
const WORKSHOP_ROOM = preload("res://workshop/room.png")  # its size gives the old scale of open_door.png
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
var lift_scene := preload("res://wakeup_first/lift.gd").new()
var time_stairs := preload("res://time_stairs/crossing.gd").new()
var panel := preload("res://power_panel/panel.gd").new()
var photo := preload("res://photo17/photo.gd").new()
var lower := preload("res://rooms/lower_floor.gd").new()
var chrono := preload("res://rooms/chrono.gd").new()
var archive := preload("res://rooms/archive.gd").new()
var cryo := preload("res://rooms/cryo.gd").new()
var echo := preload("res://rooms/echo.gd").new()
var chamber := preload("res://rooms/chamber.gd").new()
var deck := preload("res://rooms/tape_deck.gd").new()
var upper := preload("res://rooms/upper_floor.gd").new()
var papers := preload("res://papers.gd").new()
var tasks := preload("res://tasks.gd").new()
var beats := preload("res://story_beats.gd").new()
var subtitle := preload("res://subtitle.gd").new()
var route := preload("res://ward/first_route.gd").new()
var duel := preload("res://duel.gd").new()
var ending := preload("res://ending/ending.gd").new()
var draw_time := 0.
var gun_state := Gun.HIDDEN
var character := 2
var taken_by_second: Array[int] = []
var hall_flask_taken := false
var ward_flasks := 3  # one bad throw must not end the attempt
const BAG := 2  # flasks that fit in the bag, besides the one in his hand
var bag_flasks := 0
var unfinished := 0.  # reminder after leaving Camera 03 early
var depth := 0.0  # №1 rises 35 px behind the walking line and steps forward
var phone := preload("res://workshop/phone_view.gd").new()
# Old computers in creature-free rooms (Claude). S saves by hand. Caught → E loads.
const SaveGame = preload("res://save_game.gd")
const TERMINALS := {EXIT: 184.0, WORKSHOP: 900.0, OFFICE: 1417.0, CRYO: 1860.0}
var save_path := SaveGame.PATH
var save_exists := false
# A file on disk may come from an earlier playthrough, even from №1's part. Being caught
# only returns to a save made or continued in this one.
var run_saved := false
var saved_ready := false  # with everything done that the way down needs
# R restarts instantly. It sits beside E, so players never get it by accident.
@export var dev_keys := false
var pause := preload("res://pause_view.gd").new()
var map := preload("res://map/map_view.gd").new()
var recall := preload("res://recall.gd").new()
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
var room_lights := preload("res://rooms/sources.tscn").instantiate()
var audio := AudioStreamPlayer.new()
var scare := preload("res://scare.gd").new()
var layout := preload("res://rooms/layout.gd").new()
# Everything fixed to the glass: captions, papers, the safe. The room slides underneath.
var ui := Node2D.new()
var ui_lines: Array = []
var modal := Callable()
var on_ui := false
var inventory := preload("res://inventory/inventory.gd").new()
var note_read := false
var badge := preload("res://badge_view.gd").new()
var note := preload("res://note_view.gd").new()
var door := preload("res://security_door.gd").new()
var recording: Node2D

var front := preload("res://rooms/front.gd").new(self)

func _ready():
	add_child(room_lights)
	material = ShaderMaterial.new()
	material.shader = preload("res://rooms/game_paint.gdshader")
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
		if phase == WARD:
			encounter.hear(at)
			route.broke(at.x)
		elif lower.has(self,phase): lower.lure(self,at.x))
	add_child(front)
	add_child(audio)
	add_child(prompt)
	add_child(throw_prompt)
	add_child(save_prompt)
	save_exists = FileAccess.file_exists(save_path)
	add_child(ui)
	ui.draw.connect(paint_ui)
	add_child(inventory)
	add_child(subtitle)
	add_child(tasks)
	move_child(tasks,inventory.get_index())
	add_child(badge)
	add_child(note)
	add_child(phone)
	add_child(scare)
	scare.z_index = 1  # also over the time stairs
	add_child(lift_scene)
	add_child(time_stairs)
	add_child(recall)
	add_child(map)
	add_child(pause)
	add_child(panel)
	panel.connected.connect(connect_upper_floor)
	add_child(photo)
	photo.completed.connect(lower.after_photo.bind(self))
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
	lift_scene.cancel()
	time_stairs.hide()
	panel.reset()
	photo.solved = false
	photo.reset()
	scare.stop()
	saved_ready = false
	run_saved = false
	pause.hide()
	duel.time = -1.
	ending.reset()
	route.reset()
	beats.reset()
	lower.reset()
	upper.reset()
	chrono.reset()
	deck.reset()
	chamber.reset()
	echo.reset()
	archive.reset()
	front.clear()
	cryo.reset()
	papers.reset()
	tasks.reset()
	map.reset()
	recall.reset()
	map.hide()
	subtitle.clear()
	entry.time = 0.
	gun_state = Gun.HIDDEN
	note_read = false
	character = 2
	taken_by_second.clear()
	hall_flask_taken = false
	bag_flasks = 0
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
	duel.time = -1.
	ending.reset()
	entry.time = 0.
	gun_state = Gun.HIDDEN
	if from_second:
		for index in badge.collected:
			if not taken_by_second.has(index):
				taken_by_second.append(index)
		run_saved = false  # dying unsaved must not turn him back into the older man
	character = 1
	route.begin()
	beats.begin_first()
	lower.leave()
	upper.reset()
	chrono.reset()
	deck.reset()
	chamber.reset()
	echo.reset()
	archive.reset()
	front.clear()
	cryo.reset()
	papers.reset()
	tasks.begin_first()
	map.visited[1] = {}
	recall.begin_first()
	subtitle.clear()
	note_read = false
	badge.close()
	badge.collected.clear()
	bag_flasks = 0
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
		# Dying unsaved goes back to the beginning, but the torn photograph stays mended.
		var solved: bool = photo.solved
		reset()
		photo.solved = solved
		photo.reset()

func near_terminal() -> bool:
	return not intro and not charging and TERMINALS.has(phase) and absf(x-to(TERMINALS[phase])) < 110

func save_game() -> bool:
	if not near_terminal() or glass.state in [Glass.WINDUP, Glass.FLIGHT]:
		return false
	if not SaveGame.write(save_path, SaveGame.snapshot(self)):
		return false
	save_exists = true
	run_saved = true
	saved_ready = phase == WORKSHOP and phone.done()
	saved_flash = 2.
	queue_redraw()
	return true

func load_game() -> bool:
	var data := SaveGame.read(save_path)
	if data.is_empty():
		return false
	SaveGame.apply(self, data)
	run_saved = true
	saved_ready = phase == WORKSHOP and phone.done()
	queue_redraw()
	return true

func resume_or_restart():
	if again():
		SaveGame.apply(self,upper.retry)
		return
	if not run_saved or not load_game():
		restart()

func again() -> bool:
	## Caught in the dark upstairs: try that room again, not the whole floor.
	return phase == CAUGHT and not upper.retry.is_empty()

func retry_text(key_name: String) -> String:
	if again(): return key_name + "   Дахин оролдох"
	return key_name + ("   Сүүлд хадгалсан цэгээс эхлэх" if run_saved else "   Эхнээс нь эхлэх")

func reset_workshop():
	phone.hide()
	phone.read.clear()
	charge_time = 0.
	charging = false

func charged() -> bool:
	return charge_time >= CHARGE_TIME

func near_charger() -> bool:
	return absf(x-to(CHARGER_X)) < 110

func nearby() -> bool:
	return phase == EXIT and door.state == door.OPEN and x >= EXIT_X

func near_flask() -> bool:
	return character == 2 and not hall_flask_taken and glass.state == Glass.DESK and absf(x-FLASK_BASE.x) <= 90

func flask_ready() -> bool:
	## Nothing in the air and nothing in the hand.
	return glass.state == Glass.DESK or (glass.state == Glass.BROKEN and glass.time > .6)

func store_flask():
	if glass.state == Glass.HELD and bag_flasks < BAG:
		glass.state = Glass.DESK
		bag_flasks += 1
	queue_redraw()

func take_flask():
	if bag_flasks > 0 and flask_ready():
		bag_flasks -= 1
		glass.state = Glass.HELD
		glass.time = 0.
		walking = false
		frame = 0
	queue_redraw()

func flask_key() -> bool:
	## G: out of the bag into the hand, then out of the hand.
	if character != 2 or phase not in [EXIT,WARD,HOLDING,MORGUE] or lower.pushing >= 0.: return false
	if glass.state == Glass.HELD:
		frame = 0
		if lower.has(self,phase) and hiding: facing = -1  # the way out is on the right
		glass.launch(Vector2(x,encounter.GROUND if phase == WARD else FLOOR_Y if phase == EXIT else room_floor),facing,layout.width)
	elif bag_flasks > 0 and flask_ready(): take_flask()
	else: return false
	queue_redraw()
	return true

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
	if duel.active() or character != 1 or gun_state not in [Gun.COLLECTED, Gun.EQUIPPED]: return
	inventory.hide()
	gun_state = Gun.EQUIPPED if gun_state == Gun.COLLECTED else Gun.COLLECTED
	draw_time = 0.
	if phase == EXIT and not entry.finished(): facing = 1
	walking = false
	frame = 0
	hint = 0.
	queue_redraw()

func can_draw() -> bool:
	# One key from the floor to the hand. The inventory still works as well.
	return phase == EXIT and character == 1 and gun_state == Gun.COLLECTED and duel.time < 0. and not intro

func near_pistol() -> bool:
	return phase == EXIT and character == 1 and gun_state == Gun.ON_FLOOR and absf(x-PISTOL_POS.x) <= 92.

func near_order() -> bool:
	# The two loose sheets on the desk of the hall (Claude, 2026-12-23).
	return character == 1 and not intro and phase == EXIT and gun_state == Gun.HIDDEN and absf(x-264.) <= 62.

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
				and (member[3] == route.ARCHIVE_CARD or not taken_by_second.has(member[3])):
			# №1 cannot go on without the archive card, so it is always there for him.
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
	lift_scene.cancel()
	time_stairs.hide()
	panel.reset()
	photo.reset()
	subtitle.clear()
	inventory.hide()
	entered_at_distance = distance
	phase = next
	map.enter(phase)
	for layer in hall_layers:
		layer.visible = phase == EXIT
	encounter.unstage()
	encounter.crawler = phase in [MORGUE,CHAMBER,VENT,LIFT]
	encounter.visible = phase in [STAIRS,WARD,HOLDING,MORGUE,CHAMBER,VENT,LIFT] or upper.haunted(self)
	upper.retry = {}
	papers.open = ""
	upper.safe = false
	chrono.open = false
	archive.open = false
	cryo.open = false
	deck.open = false
	encounter.clock = 0.  # time in this room, also drives the first caption
	if phase == WARD:
		ward_flasks = 3 if character == 2 else 0
		if character == 2:
			route.glass.clear()
			if glass.state != Glass.HELD:
				glass.state = Glass.DESK
			glass.time = 0.
	layout.pick(self,phase)
	if layout.name != "": room_floor = layout.floor_y
	x = clampf(to(spawn),125.,layout.width-125.)
	layout.cam = layout.aim(x,1)
	slide()
	if encounter.visible: encounter.stage(layout,encounter.crawler)
	if phase in [STAIRS,WARD]: encounter.restart(phase == STAIRS,route.dark(self),x > to(1400.))
	if lower.has(self,phase): lower.enter(self,phase)
	elif upper.has(self,phase): upper.enter(self,phase)
	elif phase == ECHO: echo.enter(self)
	hiding = false
	facing = 1
	frame = 0
	walking = false
	hint = 0.
	prompt.hide()
	throw_prompt.hide()
	queue_redraw()

func at_start() -> bool:
	return x <= 170.

func at_end() -> bool:
	return x >= layout.width-250.

func to(old: float) -> float:
	return layout.to(old)

func slide():
	## Move the world, and hold everything that belongs to the glass in place.
	var cam: float = roundf(layout.cam)
	position.x = -cam
	for part in [ui,lift_scene,time_stairs,panel,photo,inventory,subtitle,tasks,badge,note,phone,scare,recall,map,pause,recording]:
		if part: part.position.x = cam
	for label in [prompt,throw_prompt,save_prompt]: label.view = cam
	encounter.slide(cam)

func catch_player():
	lift_scene.cancel()
	phase = CAUGHT
	walking = false
	subtitle.clear()
	scare.start(encounter.crawler)

func passage_input(key:Key):
	if key == KEY_ESCAPE:
		pause.open()
	elif phase == CAUGHT and key == KEY_E:
		resume_or_restart()
	elif key == KEY_G and flask_key():
		pass
	elif key == KEY_S and phase in [OFFICE,CRYO]: save_game()
	elif phase != CAUGHT and key != KEY_R and (lower.input(self,key) or upper.input(self,key) or route.input(self,key)):
		pass
	elif phase == WORKSHOP:
		if key == KEY_S:
			save_game()
		elif key == KEY_R and dev_keys:
			reset_workshop()
			set_room(WORKSHOP,245)
		elif key in [KEY_E,KEY_SPACE] and not charging:
			if near_charger():
				if charged(): phone.open()
				else: charging = true
			elif x >= to(LOCK_X) and phone.done():
				lower.unlocked = true
				set_room(POWER,306)
	elif key == KEY_R:
		if not dev_keys: return
		if phase in [WARD,CAUGHT]:
			set_room(WARD,245)
		else:
			restart()
	elif phase == CRYO and key in [KEY_E,KEY_SPACE]: cryo.input(self)
	elif phase == ECHO and key in [KEY_E,KEY_SPACE]: echo.input(self)
	elif phase == ESCAPE and key in [KEY_E,KEY_SPACE]:
		if ending.at_gate(self): ending.leave(self)
	elif phase == STAIRS and key in [KEY_E,KEY_SPACE]:
		if ending.at_climb(self):
			set_room(ECHO,290)
		elif x >= to(1590):
			set_room(WARD,245)
		elif absf(x-to(500)) < 100:
			set_room(EXIT,1690)
			facing = -1
	elif phase == CONTROL and key == KEY_E:
		if near_monitor():
			open_recording()
		elif beats.near_form(self):
			subtitle.clear()
			beats.open_form()
		elif absf(x-to(ControlRoom.DOOR_X)) < 110:
			set_room(OFFICE,1640)
			facing = -1
	elif phase == WARD and not glass.throwing():
		if key == KEY_S and x <= to(360):
			hiding = not hiding
			x = to(245)
			facing = -1 if hiding else 1
			walking = false
			frame = 0
		elif key in [KEY_E,KEY_SPACE]:
			if x >= to(1610):
				set_room(WORKSHOP,245)
			elif x <= to(360) and not hiding and ward_flasks > 0 and glass.state == Glass.DESK:
				ward_flasks -= 1
				glass.state = Glass.HELD
			elif more_flasks():
				ward_flasks -= 1
				bag_flasks += 1
	queue_redraw()

func more_flasks() -> bool:
	## One is in his hand already, the next goes into the bag.
	return x <= to(360) and not hiding and ward_flasks > 0 and glass.state == Glass.HELD and bag_flasks < BAG

func draw_passage(feet:Vector2):
	prompt.hide()
	var at := feet-Vector2(0,209)
	if phase == CAUGHT or phase == END:
		draw_rect(layout.view(),Color("050713c9"))
		if phase == CAUGHT:
			caption(385,"Баригдлаа",42,PALE)
			caption(460,retry_text("E"),26,AMBER)
		else:
			caption(385,"Буцах зам нээгдэж байна.",40,PALE)
			caption(460,"R   Дахин эхлэх",26,AMBER)
	elif phase == ESCAPE:
		if ending.at_gate(self): prompt.show_at(at,"Гарах")
	elif phase == STAIRS:
		if ending.at_climb(self): prompt.show_at(at,"Дээш гарах")
		elif character == 1 and gun_state == Gun.HIDDEN:
			route.prompts(self,at)
			return
		elif x >= to(1590): prompt.show_at(at,"Ажиглалтын тасаг")
		elif absf(x-to(500)) < 100: prompt.show_at(at,"Буцах")
		if ending.taken:
			if encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB):
				caption(65,"Шатаар дээш гар",25,PALE)
		elif gun_state != Gun.HIDDEN and (encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB)):
			caption(65,"Зүүн хаалгаар танхимд буц",25,PALE)
		elif encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB):
			caption(65,"Шатны хонгил     ·     Баруун талын гэрэлтэй хаалга руу яв",25,PALE)
	elif phase == CONTROL:
		if recording: return
		if beats.near_form(self):
			show_item_hint(layout.spot(beats.CABINET),"Урагдсан хуудас үзэх" if not beats.form_read else "Зөвшөөрлийн хуудас")
		elif near_monitor():
			prompt.show_at(at-Vector2(0,147),"Камер 03 үзэх" if upper.tape else "Хальсгүй байна","E" if upper.tape else "")
		elif absf(x-to(ControlRoom.DOOR_X)) < 110:
			prompt.show_at(at,"Ажлын өрөө")
		if unfinished > 0.:
			caption(65,"Бичлэг дуусаагүй. Дахин үз",25,PALE)
		elif gun_state != Gun.HIDDEN and (hint > 0 or Input.is_physical_key_pressed(KEY_TAB)):
			caption(65,"Танхимд буцаж, цагийн машины дэргэдээс бууг ол" if gun_state == Gun.ON_FLOOR else "Танхимд буц",25,PALE)
		elif encounter.clock < 3. or Input.is_physical_key_pressed(KEY_TAB):
			caption(65,"Хяналтын өрөө     ·     Гэрэлтэй дэлгэцэд ойрт",25,PALE)
	elif upper.has(self,phase):
		upper.prompts(self,at)
		if phase == OFFICE: draw_terminal(at)
	elif phase == ECHO: echo.prompts(self,at)
	elif phase == CRYO:
		cryo.prompts(self,at)
		if not cryo.open: draw_terminal(at)
	elif character == 2 and (phase == POWER or lower.has(self,phase)): lower.prompts(self,at)
	elif character == 1 and phase in [WARD,WORKSHOP,POWER]:
		route.prompts(self,at)
	elif phase == WORKSHOP:
		if phone.visible: return
		# The charger's amber lamp brightens while the phone fills up.
		var glow := 0.3 + 0.7*minf(charge_time/CHARGE_TIME,1.)
		for i in range(7,0,-1):
			draw_circle(layout.spot(Vector2(975,511)),i*(3.+4.*glow),Color(AMBER,.03*glow))
		if charging:
			caption(65,"Цэнэглэж байна…  %d%%" % int(phone.charge*minf(charge_time/CHARGE_TIME,1.)),25,AMBER)
		elif near_charger():
			prompt.show_at(at,"Утас үзэх" if charged() else "Цэнэглэх")
		elif x >= to(LOCK_X) and phone.done():
			prompt.show_at(at,"Түгжээ тайлах")
		if not charging:
			draw_terminal(at)
		var task := "Ширээн дээрх цэнэглэгчид утсаа цэнэглэ"
		if charged():
			task = "Утсандаа хадгалсан гурван тэмдэглэлээ унш" if not phone.done() else "Баруун хаалганы түгжээг тайл"
		if not charging and (encounter.clock < 3 or Input.is_physical_key_pressed(KEY_TAB) or (x >= to(LOCK_X) and not phone.done())):
			caption(65,"Багажийн өрөө     ·     " + task,25,PALE)
	elif not glass.throwing():
		if x >= to(1610):
			prompt.show_at(at,"Гарах")
		elif x <= to(360):
			if glass.state == Glass.DESK and not hiding and ward_flasks > 0:
				show_item_hint(layout.spot(Vector2(285,451))+flask_rect().size*.5*layout.scale,"Колбо авах")
				if prompt.visible: throw_prompt.show_at(at,"Нуугдах","S")
			elif more_flasks():
				show_item_hint(layout.spot(Vector2(285,451))+flask_rect().size*.5*layout.scale,"Цүнхэнд хийх")
				if prompt.visible: throw_prompt.show_at(at,"Нуугдах","S")
			elif hiding and glass.state == Glass.HELD:
				prompt.show_at(at,"Зүүн тийш шидэх","G")
			else:
				prompt.show_at(at,"Гарч ирэх" if hiding else "Нуугдах","S")
				if hiding and bag_flasks > 0 and flask_ready(): throw_prompt.show_at(at-Vector2(0,52),"Колбо гаргах","G")
			if hiding and (glass.state == Glass.FLIGHT or encounter.mode in [encounter.ALERT,encounter.RUSH]):
				prompt.hide()
		elif glass.state == Glass.HELD:
			prompt.show_at(at,"Шидэх","G")
		elif bag_flasks > 0 and flask_ready():
			prompt.show_at(at,"Колбо гаргах","G")
		if Input.is_physical_key_pressed(KEY_TAB) or (ward_flasks < 3 and glass.state != Glass.HELD and encounter.mode == encounter.PATROL):
			caption(65,"Ширээний ард нуугдаад колбо шид. Араатан өнгөртөл хүлээ" if ward_flasks > 0 or bag_flasks > 0 or glass.state == Glass.HELD
				else "Колбо дууслаа.     " + retry_text("Esc, L"),24,PALE)

const SEEN := 5.9  # seconds into Camera 03

func near_monitor() -> bool:
	if phase == CONTROL:
		return character == 1 and absf(x-to(ControlRoom.SCREEN.x)) <= 185.
	return preview_camera and not intro and phase == EXIT and absf(x-MONITOR.x)<145 and not door.busy()

func open_recording():
	if not near_monitor() or recording or badge.visible:
		return
	if phase == CONTROL and not upper.tape: return
	if phase == CONTROL and not deck.cued:
		deck.begin()
		queue_redraw()
		return
	# Load on demand. The recording references this room's art and team list.
	recording = load("res://camera/security_camera.tscn").instantiate()
	recording.embedded = true
	recording.dismissed.connect(leave_recording)
	if phase == CONTROL and character == 1:
		recording.finished.connect(archive_finished)
	if phase == CONTROL:
		prompt.hide()
		frame = 0
		walking = false
		facing = 1 if x <= to(ControlRoom.SCREEN.x) else -1
		recording.hide()
		recording.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(recording)
	slide()
	queue_redraw()

func leave_recording():
	# After the last shot everything that matters has been seen.
	if phase == CONTROL and character == 1 and gun_state == Gun.HIDDEN:
		if recording.clock >= SEEN: archive_finished()
		else: unfinished = 4.
	close_recording()

func archive_finished():
	if gun_state == Gun.HIDDEN:
		gun_state = Gun.ON_FLOOR
		recall.learn("camera")
		hint = 4.

func close_recording():
	monitor_zoom = 0.
	if recording:
		recording.process_mode = Node.PROCESS_MODE_DISABLED
		recording.hide()
		recording.queue_free()
		recording = null
		queue_redraw()

func connect_upper_floor():
	route.power = true
	route.refused = 6.
	queue_redraw()

func _unhandled_key_input(event: InputEvent):
	if panel.visible:
		if event.pressed and not event.echo: panel.key(event.physical_keycode)
		return
	if photo.visible:
		if event.pressed and not event.echo: photo.key(event.physical_keycode)
		return
	if scare.active(): return
	if recording and not recording.visible and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_recording()
		return
	if drawing_gun() or entering_hall() or duel.active() or recording or badge.visible or not event.pressed or event.echo:
		return
	if pause.visible:
		pause.key(event.physical_keycode)
		return
	if phase == HOLDING and lower.entering_bed():
		if event.physical_keycode == KEY_ESCAPE: pause.open()
		return
	if map.visible:
		map.key(event.physical_keycode)
		return
	if recall.visible:
		recall.key(event.physical_keycode)
		return
	if lift_scene.visible:
		if event.physical_keycode == KEY_ESCAPE: pause.open()
		elif event.physical_keycode == KEY_SPACE: lift_scene.finish()
		return
	if time_stairs.visible:
		if event.physical_keycode == KEY_ESCAPE: pause.open()
		else: time_stairs.key(event.physical_keycode)
		return
	if phase == FINALE:
		if event.physical_keycode == KEY_ESCAPE:
			if ending.time >= ending.DONE: get_tree().quit()
			else: pause.open()
		elif event.physical_keycode == KEY_R and ending.time >= ending.DONE: reset()
		return
	if beats.busy(): return
	if papers.open != "":
		if event.physical_keycode in [KEY_ESCAPE,KEY_E,KEY_SPACE]:
			recall.after(papers.open)
			papers.open = ""
			queue_redraw()
		return
	if archive.open:
		archive.key(self,event.physical_keycode)
		queue_redraw()
		return
	if cryo.open:
		cryo.key(event.physical_keycode)
		queue_redraw()
		return
	if chamber.choosing:
		chamber.key(event.physical_keycode)
		queue_redraw()
		return
	if deck.open:
		deck.key(self,event.physical_keycode)
		queue_redraw()
		return
	if chrono.open:
		chrono.key(event.physical_keycode)
		queue_redraw()
		return
	if upper.safe:
		upper.key(self,event.physical_keycode)
		queue_redraw()
		return
	if beats.reading:
		beats.key(self,event.physical_keycode)
		queue_redraw()
		return
	if route.reading:
		if event.physical_keycode in [KEY_ESCAPE,KEY_E,KEY_SPACE]:
			route.reading = false
			recall.after("report")
			queue_redraw()
		return
	if ending.showing:
		if event.physical_keycode in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
			ending.showing = false
			hint = 5.
			queue_redraw()
		return
	if phone.visible:
		var was: int = phone.reading
		phone.key(event.physical_keycode)
		if was >= 0 and phone.reading < 0: recall.after("phone%d" % was)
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
	if event.physical_keycode == KEY_M:
		if not intro and not charging and not door.busy() and not glass.throwing() and lower.pushing < 0. and lower.gate < 0.:
			map.open()
			queue_redraw()
		return
	if event.physical_keycode == KEY_N:
		if not intro and not charging and not door.busy() and not glass.throwing() and lower.pushing < 0. and lower.gate < 0. and phase not in [CAUGHT,END]:
			recall.open_list()
			queue_redraw()
		return
	if event.physical_keycode == KEY_L and intro and character == 2 and not intro.rising and load_game():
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
			if duel.ready(self):
				duel.start(self)
				queue_redraw()
			elif can_draw():
				toggle_gun()
			else: flask_key()
		KEY_E:
			if near_pistol():
				gun_state = Gun.COLLECTED
				prompt.hide()
				time_stairs.open()
				queue_redraw()
				return
			if ending.near_stone(self):
				beats.start_vow(self)
				queue_redraw()
				return
			if near_flask():
				hall_flask_taken = true
				glass.state = Glass.HELD
				frame = 0
				walking = false
				queue_redraw()
				return
			if near_order():
				frame = 0
				papers.read("order")
				queue_redraw()
				return
			if near_note():
				frame = 0
				note_read = true
				note.show()
				prompt.hide()
				queue_redraw()
				return
			if beats.near_eyes(self) and nearby_badge() < 0:
				beats.close_eyes(self)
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
		KEY_R:
			if dev_keys: restart()
		KEY_ESCAPE: pause.open()

func _process(delta):
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	running = Input.is_physical_key_pressed(KEY_SHIFT)
	advance(int(right)-int(left), delta)
	tasks.refresh(Input.is_physical_key_pressed(KEY_TAB))

func advance(direction: int, delta: float):
	if panel.visible:
		panel.advance(delta)
		return
	if photo.visible or pause.visible or map.visible or recall.listing: return
	if scare.active():
		scare.advance(delta)
		return
	if recall.active():
		recall.advance(delta)
		return
	if lift_scene.visible and lower.gate >= 1.4: return
	if time_stairs.visible:
		time_stairs.advance(delta)
		return
	subtitle.advance(delta)
	tasks.advance(self,delta)
	upper.wrong = maxf(0.,upper.wrong-delta)
	upper.since += delta
	if upper.wrong > 0.: queue_redraw()
	if recording and not recording.visible:
		monitor_zoom = minf(1., monitor_zoom + delta/ControlRoom.ZOOM_TIME)
		if monitor_zoom >= 1.:
			recording.show()
			recording.process_mode = Node.PROCESS_MODE_INHERIT
		queue_redraw()
		return
	if phase == ARCHIVE: archive.advance(delta)
	if phase == CRYO: cryo.advance(self,delta)
	if archive.open or cryo.open:
		queue_redraw()
		return
	if chamber.choosing:
		chamber.time += delta
		queue_redraw()
		return
	if deck.open:
		deck.advance(delta)
		queue_redraw()
		return
	if phase == CHRONO: chrono.advance(self,delta)
	if chrono.open:
		queue_redraw()
		return
	if inventory.visible or recording or badge.visible or note.visible or phone.visible or ending.showing or route.reading or papers.open != "" or upper.safe:
		return
	if beats.advance(self,delta):
		elapsed += delta
		queue_redraw()
		return
	if phase == FINALE:
		elapsed += delta
		ending.advance(self,delta)
		queue_redraw()
		return
	if duel.active():
		elapsed += delta
		duel.advance(delta)
		pulse = duel.flash()
		if duel.finished(): hint = 5.
		queue_redraw()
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
	unfinished = maxf(0,unfinished-delta)
	if phase == WARD and glass.state == Glass.BROKEN and glass.time > 1.4 and ward_flasks > 0:
		glass.state = Glass.DESK
	hint = maxf(0,hint-delta)
	var old := x
	if door.state == door.APPROACH:
		x = move_toward(x,door.STAND_X,SPEED*delta)
	elif phase == HOLDING and lower.approaching_bed:
		lower.approach_bed(self,delta)
	elif phase == HOLDING and lower.entering_bed():
		running = false
	elif not hiding and not charging and not door.busy() and not glass.throwing() and lower.pushing < 0. and lower.gate < 0.:
		x = lower.limit(self,x,clampf(x+direction*(RUN if running else SPEED)*delta,125,duel.STOP_X if duel.waiting(self) else layout.width-125.))
	frame = 0
	walking = x != old
	if walking:
		facing = 1 if x > old else -1
		distance += absf(x-old)
		frame = ([1,2,0,2] if character == 2 else [1,2,3,2])[int(distance/42)%4]
		depth = move_toward(depth,0.,absf(x-old)*.4)
	if phase == ECHO:
		x = echo.limit(old,x)
		echo.advance(self,delta)
	route.advance(self,delta,old)
	layout.follow(x,facing,delta)
	front.advance(delta)
	slide()
	if lower.has(self,phase):
		lower.advance(self,delta)
		if phase == VENT and x >= to(1700.): set_room(CRYO,290)
	if phase == WARD or upper.haunted(self):
		if upper.calm > 0.: upper.listen(self,delta)
		elif encounter.advance(x,hiding,walking,delta,running):
			catch_player()
	elif phase in [STAIRS,CONTROL,ESCAPE,POWER,REST,CANTEEN,CHRONO,ARCHIVE,OFFICE,ECHO,CRYO,CHAMBER,HOLDING,MORGUE,VENT,LIFT]:
		encounter.clock += delta
	elif phase == WORKSHOP:
		encounter.clock += delta
		if charging:
			charge_time = minf(charge_time+delta,CHARGE_TIME)
			if charged():
				charging = false
				phone.boot = 0.
				phone.open()
	else:
		door.advance(x,delta)
	if door.state == door.OPENING:
		facing = 1
		frame = 0
	queue_redraw()

func caption(y: float, message: String, size: int, color: Color):
	write_on(self,y,message,size,color)

func write_on(canvas: Node2D, y: float, message: String, size: int, color: Color):
	if canvas == self and phase != FINALE:
		# While the room is being drawn its captions wait for the glass above it.
		if not on_ui:
			ui_lines.append([y,message,size,color])
			return
		canvas = ui
	if y < 100:
		canvas.draw_string_outline(font,Vector2(0,y),message,HORIZONTAL_ALIGNMENT_CENTER,1860,size,6,Color("090d14"))
	canvas.draw_string(font,Vector2(0,y),message,HORIZONTAL_ALIGNMENT_CENTER,1860,size,color)

func light_strength(at_x: float, source: Vector2, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(at_x - source.x))

func paint_ui():
	on_ui = true
	if modal.is_valid(): modal.call(self)
	for entry in ui_lines: caption(entry[0],entry[1],entry[2],entry[3])
	on_ui = false

func room_tint(at_x: float) -> Color:
	if phase == POWER:
		var lamp := light_strength(at_x,Vector2(to(route.LEVER_X),0),620.)*(.15 if route.power else 1.)
		return Color("8790ad").lerp(Color(1.45,1.15,.8),lamp)
	if phase == REST: return Color("8d97b6").lerp(Color(1.4,1.14,.84),light_strength(at_x,Vector2(to(905),0),440.))
	if phase == CHAMBER and chamber.past: return Color("9a93a0").lerp(Color(1.4,1.14,.84),light_strength(at_x,Vector2(1684,0),620.))
	if phase == OFFICE: return Color("7f8aa8").lerp(Color(1.3,1.08,.82),light_strength(at_x,Vector2(to(1040),0),340.))
	if phase == LIFT: return Color("7a86a6").lerp(Color(1.2,.72,.68),light_strength(at_x,Vector2(to(1270),0),430.))
	if phase == WARD and route.dark(self): return Color("4a5268")
	if phase == ESCAPE: return ending.exit_tint(at_x-layout.spans.back()[2])
	if phase == CONTROL:
		var glow := light_strength(at_x,Vector2(to(ControlRoom.SCREEN.x),0),510.)
		return Color("959fbb").lerp(Color(.98,1.12,1.24),glow)
	if phase != EXIT:
		return Color("535c73") if hiding else Color("adb9d1")
	return hall_tint(at_x)

func hall_tint(at_x: float) -> Color:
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
		Rect2(0,0,FLASK.get_width(),FLASK.get_height()*FLASK_FOOT),
		Color(1.9,1.95,2.1) if lower.has(self,phase) else room_tint(at.x))  # must be seen in the dark rooms
	draw_set_transform(Vector2.ZERO)

func draw_first():
	# №1 is unconscious, separate from the five searchable badges.
	var centre := Vector2(462,707)
	var size := Wakeup.FIRST.size * .50
	draw_set_transform(centre - Vector2(0,4),0,Vector2(134,8))
	draw_circle(Vector2.ZERO,1,Color("050610c2"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(Wakeup.SHEET,Rect2(centre-Vector2(size.x*.5,size.y),size),Wakeup.FIRST,room_tint(centre.x))

func light_actor(sheet: Texture2D, crop: Rect2, size: Vector2, feet: Vector2, facing_now: float):
	# The hall shader throws this figure's shadow across the floor.
	var uv := crop.position / sheet.get_size()
	var span := crop.size / sheet.get_size()
	var warm := light_strength(feet.x, MACHINE_LIGHT, LIGHT_RADIUS)
	lighting.set_shader_parameter("poses", sheet)
	lighting.set_shader_parameter("feet", feet)
	lighting.set_shader_parameter("body_size", size)
	lighting.set_shader_parameter("atlas_rect", Vector4(uv.x, uv.y, span.x, span.y))
	lighting.set_shader_parameter("facing", facing_now)
	lighting.set_shader_parameter("warm_strength", warm)
	lighting.set_shader_parameter("cool_strength", light_strength(feet.x, CEILING, 630.0) * (1.0 - warm * 0.8))
	lighting.set_shader_parameter("flash", pulse)

func _draw():
	ui_lines.clear()
	modal = Callable()
	ui.queue_redraw()
	throw_prompt.hide()
	save_prompt.hide()
	if phase == FINALE:
		prompt.hide()
		ending.paint_finale(self)
		return
	var feet := Vector2(round(x), FLOOR_Y if phase == EXIT else room_floor)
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
		if duel.active() and duel.aim_pose() >= 0:
			sheet = duel.AIM
			crop = Rect2(duel.aim_pose()*368,0,368,460)
	elif beats.kneeling >= 0.:
		sheet = Wakeup.SHEET
		crop = Wakeup.POSES[4 if beats.kneeling < .3 or beats.kneeling > 1.8 else 3][1]
		size = crop.size * .55
	elif hiding:
		sheet = Wakeup.SHEET
		crop = Wakeup.POSES[3][1]
		size = crop.size * .48
		if character == 1:
			sheet = route.Stand
			crop = route.CROUCH
			size = crop.size * .5
			flip = -1
	elif glass.state == Glass.FLIGHT and glass.throwing():
		# Open palm at release. Keep the back foot planted.
		crop = Rect2(384,70,384,407)
		feet.x += 43*facing
		size = crop.size * .69
	elif glass.state == Glass.HELD and not walking:
		crop = Rect2(388,524,286,469)
		size = crop.size * (BODY_HEIGHT / crop.size.y)
	if phase == EXIT:
		light_actor(sheet,crop,size,feet,float(facing*flip))
		if ending.taken:
			draw_texture(ending.GONE,ending.STONE-ending.GONE.get_size()*.5)
		draw_monitor(0.5+0.5*sin(elapsed*3.6))
		if not hall_flask_taken:
			draw_texture_rect(FLASK,flask_rect(),false,room_tint(FLASK_BASE.x))
		if character == 2:
			draw_first()
		draw_team(BACK_ROW)
		if character == 1:
			if duel.fired() >= 0.: duel.paint_second(self)
			else: entry.paint(self)
	else:
		if encounter.visible and not encounter.show_behind_parent: layout.paint(self)
		if upper.has(self,phase): upper.paint_room(self)
		if phase == CHAMBER: chamber.paint_room(self)
		if phase == ECHO: echo.paint_room(self)
		if phase == CRYO: cryo.paint_room(self)
		if phase == POWER:
			route.paint_switches(self)
		if phase == STAIRS and character == 1 and not ending.taken:
			route.paint_lamps(self)
		if phase == WARD and character == 1:
			if route.dark(self): route.paint_dark(self)
			route.paint_glass(self)
		if phase == ESCAPE:
			layout.paint(self)
		if phase == CONTROL:
			ControlRoom.paint(self,layout,elapsed,monitor_zoom)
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
			layout.paint(self)
			if character == 1 or lower.unlocked:
				var k := Vector2(1860,846)/WORKSHOP_ROOM.get_size()
				draw_texture_rect(route.OPEN_DOOR,layout.area(Rect2(Vector2(1540,300)*k,route.OPEN_DOOR.get_size()*k)),false)
		draw_set_transform(feet,0,Vector2(98,8))
		draw_circle(Vector2.ZERO,1,Color("03050ac0"))
		draw_set_transform(Vector2.ZERO)
		if phase == WARD:
			for i in ward_flasks:
				draw_texture_rect(FLASK,layout.area(Rect2(Vector2(285-i*47,451),flask_rect().size)),false)
	if not hiding and lower.bed_time < 0. and glass.state in [Glass.HELD, Glass.WINDUP]:
		var grip: Vector2 = [Vector2(48,-168),Vector2(54,-161),Vector2(39,-143)][frame]
		if glass.state == Glass.WINDUP or (walking and frame == 0):
			grip = Vector2(11,-127)
		draw_glass(feet+Vector2(grip.x*facing,grip.y+25),0)
	var tint_now := room_tint(feet.x)
	var special: Array = lower.pose(self) if character == 2 and lower.has(self,phase) else []
	if not special.is_empty():
		sheet = special[0]
		if sheet == lower.BED_SHEET: flip = facing # The bed rail is fixed in world space.
		crop = special[1]
		size = crop.size*float(special[2])
		feet.y += special[3]
		tint_now = special[4]
	# Raised hiding poses have a different ground plane. Keep their authored
	# darkness, as well as the original wake-up fade and cinematic tints.
	var custom_pose := hiding or not special.is_empty()
	var lit := not intro and (phase == EXIT or layout.name != "")
	if lit:
		room_lights.draw_actor(self,sheet,crop,size,feet,facing*flip,custom_pose)
	if not lit or custom_pose:
		draw_set_transform(feet,0,Vector2(facing*flip,1))
		draw_texture_rect_region(sheet,Rect2(Vector2(-size.x/2,-size.y),size),crop,tint_now)
		draw_set_transform(Vector2.ZERO)
	if glass.state == Glass.FLIGHT:
		draw_glass(glass.position_at(glass.time),glass.direction*glass.time*8.)
	if phase == EXIT:
		draw_team(FRONT_ROW)
		if gun_state == Gun.ON_FLOOR and character == 1:
			Pistol.draw(self,PISTOL_POS,true,pow(maxf(0.,cos(elapsed*3.)),10.))
	if phase == EXIT and ending.taken:
		# Without the stone the machine is only metal. The cold ceiling light is left.
		draw_rect(Rect2(0,0,1860,846),Color(.012,.02,.055,.36))
	if character == 2 and lower.has(self,phase): lower.paint_over(self)
	duel.paint_flash(self,feet)
	if character == 1: route.paint_noise(self,feet)
	if papers.open != "":
		prompt.hide()
		modal = papers.paint
		return
	if archive.open:
		prompt.hide()
		modal = archive.paint_close
		return
	if cryo.open:
		prompt.hide()
		modal = cryo.paint_keys
		return
	if chamber.choosing:
		prompt.hide()
		modal = chamber.paint_choice
		return
	if deck.open:
		prompt.hide()
		modal = deck.paint
		return
	if chrono.open:
		prompt.hide()
		modal = chrono.paint_close
		return
	if upper.safe:
		prompt.hide()
		modal = upper.paint_safe
		return
	if beats.reading:
		prompt.hide()
		modal = beats.paint_form
		return
	if route.reading:
		prompt.hide()
		modal = route.paint_report
		return
	glass.draw_break(self,feet.y)
	if ending.showing:
		prompt.hide()
		ending.paint_stone(self)
		return
	if inventory.visible or drawing_gun() or entering_hall() or duel.active() or beats.busy():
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
		if save_exists and character == 2 and not intro.rising:
			caption(805,"L   Хадгалсан цэгээс үргэлжлүүлэх",22,PALE)
		return
	if badge.visible or recording or note.visible or door.busy() or glass.throwing():
		prompt.hide()
	if badge.visible or recording or note.visible:
		return
	if not door.busy() and not glass.throwing():
		draw_interaction(feet + Vector2(0,-209))
		draw_terminal(feet + Vector2(0,-209))
		if can_draw():
			throw_prompt.show_at(feet + Vector2(0,-313 if prompt.visible or save_prompt.visible else -209),"Буугаа гаргах","G")
		if glass.state == Glass.HELD and prompt.visible and prompt.key != "G":
			var offset := -171 if x > 200 and prompt.left > 0 else 171
			if prompt.left < 0:
				offset = -320
			throw_prompt.show_at(feet + Vector2(offset,-209),"Шидэх","G")
	if pulse > 0:
		draw_rect(Rect2(0,0,1860,846),Color(0.66,0.8,1,pulse*0.12))

func draw_terminal(chest: Vector2):
	if near_order(): chest.y -= 56.  # the order lies beside the same screen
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
	elif duel.ready(self):
		prompt.show_at(chest,"Буудах","G")
	elif ending.near_stone(self):
		show_item_hint(ending.STONE,"Чулуу авах")
	elif near_flask():
		show_item_hint(flask_rect().get_center(),"Колбо авах")
	elif near_order():
		show_item_hint(Vector2(268,612),"Тушаал унших")
	elif near_note():
		prompt.show_at(chest,"Унших")
	elif beats.near_eyes(self) and badge_index < 0:
		show_item_hint(beats.FACE,"Нүдийг нь аних")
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
		var task := "Хаалгаар гар" if character == 2 else "Камерын архив дээд давхарт байна. Хаалгаар гар" if recall.knows("order") else "Ширээн дээрх албан бичгийг унш"
		if ending.taken:
			task = "Хаалгаар гараад шатаар дээш яв"
		elif duel.finished():
			task = "Машин доторх чулууг ав"
		elif duel.waiting(self) and gun_state == Gun.COLLECTED:
			task = "Буугаа гарга"
		elif gun_state == Gun.ON_FLOOR:
			task = "Цагийн машины зүүн талд унасан бууг ол"
		elif gun_state == Gun.EQUIPPED:
			task = "Гар буу гарт байна"
		elif gun_state == Gun.COLLECTED:
			task = "Гар бууг авлаа"
		elif door.state != door.OPEN:
			task = "Уншигчид картаа уншуул" if badge.collected else "Хаалга нээх үнэмлэх ол"
		caption(65,task,27,PALE)
