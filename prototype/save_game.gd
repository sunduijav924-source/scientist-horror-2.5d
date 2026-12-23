extends RefCounted
## Manual saves at the old computers (Claude, 2026-12-22). Approved rule: the player
## saves only at a terminal in a room the creature never enters. Nothing saves on its
## own when rooms, puzzles or characters change. See scientist-art/GAMEPLAY.md.

const PATH := "user://save.json"
const VERSION := 1

static func snapshot(game) -> Dictionary:
	var glass_state: int = game.glass.state
	if glass_state not in [game.Glass.DESK, game.Glass.HELD]:
		glass_state = game.Glass.BROKEN
	return {
		"version": VERSION,
		"character": game.character,
		"gun_state": game.gun_state,
		"entry_seen": game.entry.finished(),
		"duel_done": game.duel.finished(),
		"stone": game.ending.taken,
		"power": game.route.power,
		"photo": game.photo.solved,
		"lower_open": game.lower.unlocked,
		"tape": game.upper.tape,
		"chrono": game.chrono.solved,
		"archive": game.archive.solved,
		"cryo": game.cryo.solved,
		"cued": game.deck.cued,
		"named": game.upper.named,
		"upper_seen": game.upper.visited,
		"papers": game.papers.seen.keys(),
		"tried": game.route.tried,
		"map": game.map.visited[game.character].keys(),
		"memory": game.recall.known[game.character].keys(),
		"tasks": game.tasks.history[game.character],
		"eyes_closed": game.beats.eyes_closed,
		"eyes_noticed": game.beats.eyes_noticed,
		"form_read": game.beats.form_read,
		"report_read": game.route.report_read,
		"floor_glass": Array(game.route.glass),
		"room": game.phase,
		"x": game.x,
		"long_rooms": true,
		"door_open": game.door.state == game.door.OPEN,
		"collected": Array(game.badge.collected),
		"taken_by_second": Array(game.taken_by_second),
		"hall_flask_taken": game.hall_flask_taken,
		"glass": glass_state,
		"bag_flasks": game.bag_flasks,
		"note_read": game.note_read,
		"phone_read": Array(game.phone.read),
		"charge_time": game.charge_time,
	}

static func write(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != VERSION:
		return {}
	return data

static func ints(values) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out

static func apply(game, data: Dictionary):
	game.close_recording()
	game.badge.close()
	game.note.hide()
	game.phone.hide()
	game.charging = false
	game.character = int(data.character)
	game.gun_state = int(data.get("gun_state",game.Gun.HIDDEN)) if game.character == 1 else game.Gun.HIDDEN
	game.entry.time = game.entry.DURATION if game.character == 1 and data.get("entry_seen",false) else 0.
	game.duel.time = game.duel.DONE if game.character == 1 and data.get("duel_done",false) else -1.
	game.ending.reset()
	game.ending.taken = game.character == 1 and bool(data.get("stone",false))
	game.beats.reset()
	game.subtitle.clear()
	game.beats.eyes_closed = bool(data.get("eyes_closed",false))
	game.beats.eyes_noticed = bool(data.get("eyes_noticed",false))
	game.beats.form_read = bool(data.get("form_read",false))
	if game.beats.form_read: game.beats.gap = Vector2.ZERO
	game.lower.reset()
	game.upper.reset()
	game.chrono.reset()
	game.deck.reset()
	game.chamber.reset()
	game.archive.reset()
	game.cryo.reset()
	game.echo.reset()
	game.papers.reset()
	game.tasks.reset()
	if data.get("photo",false): game.photo.solved = true
	game.lower.unlocked = bool(data.get("lower_open",false))
	# Files from before the tape existed: whoever has seen Camera 03 had it.
	game.upper.tape = bool(data.get("tape",game.gun_state != game.Gun.HIDDEN))
	if bool(data.get("chrono",game.upper.tape)): game.chrono.finish()
	if bool(data.get("archive",game.upper.tape)): game.archive.finish()
	if bool(data.get("cryo",false)): game.cryo.finish()
	game.deck.cued = bool(data.get("cued",game.gun_state != game.Gun.HIDDEN))
	game.upper.named = bool(data.get("named",false))
	game.upper.visited = bool(data.get("upper_seen",game.upper.tape))
	for id in data.get("papers",[]): game.papers.seen[id] = true
	game.map.reset()
	for room in data.get("map",[]): game.map.visited[game.character][int(room)] = true
	game.tasks.history[game.character] = Array(data.get("tasks",[]))
	game.route.reset()
	game.route.tried = bool(data.get("tried",false))
	game.route.power = bool(data.get("power",false))
	game.route.report_read = bool(data.get("report_read",false))
	for at in data.get("floor_glass",[]): game.route.glass.append(float(at))
	if game.character == 1 and game.route.glass.is_empty(): game.route.glass.append(game.route.NEAR_GLASS)
	game.draw_time = game.DRAW_TICKS.back()/24.
	game.taken_by_second = ints(data.taken_by_second)
	game.hall_flask_taken = bool(data.hall_flask_taken)
	game.bag_flasks = int(data.get("bag_flasks",0)) if game.character == 2 else 0
	game.badge.collected = ints(data.collected)
	game.note_read = bool(data.get("note_read",false))
	game.phone.read = ints(data.phone_read)
	game.recall.reset()
	if data.has("memory"):
		for id in data.memory: game.recall.learn(id)
	else:
		# Files from before the memories existed: whatever was read is remembered.
		for id in game.papers.seen: game.recall.learn(id)
		for i in game.phone.read: game.recall.learn("phone%d" % i)
		if game.route.report_read: game.recall.learn("report")
		if game.beats.form_read: game.recall.learn("form")
		if game.gun_state != game.Gun.HIDDEN: game.recall.learn("camera")
	game.charge_time = float(data.charge_time)
	game.door.reset()
	if data.door_open:
		game.door.state = game.door.OPEN
		game.door.progress = 1.
		game.door.panel.set_shader_parameter("unlocked", true)
		game.door.panel.set_shader_parameter("opening", 1.)
	game.glass.state = int(data.glass)
	game.glass.time = 99. if game.glass.state == game.Glass.BROKEN else 0.
	game.intro = null
	game.depth = 0.
	game.set_room(int(data.room), float(data.x))
	if data.get("long_rooms",false):
		# Older files hold a place in the short rooms, and set_room carries it over.
		game.x = float(data.x)
		game.layout.cam = game.layout.aim(game.x,1)
		game.slide()
