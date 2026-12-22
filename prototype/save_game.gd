extends RefCounted
## Manual saves at the old computers (Claude, 2026-12-22). Approved rule: the player
## saves only at a terminal in a room the creature never enters. Nothing saves on its
## own when rooms, puzzles or characters change. See scientist-art/GAMEPLAY.md.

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
		"room": game.phase,
		"x": game.x,
		"door_open": game.door.state == game.door.OPEN,
		"collected": Array(game.badge.collected),
		"taken_by_second": Array(game.taken_by_second),
		"hall_flask_taken": game.hall_flask_taken,
		"glass": glass_state,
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
	game.draw_time = game.DRAW_TICKS.back()/24.
	game.taken_by_second = ints(data.taken_by_second)
	game.hall_flask_taken = bool(data.hall_flask_taken)
	game.badge.collected = ints(data.collected)
	game.note_read = bool(data.get("note_read",false))
	game.phone.read = ints(data.phone_read)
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
