extends RefCounted
## Rooms longer than the screen, all at the scale of the first hall (Claude, 2026-12-23).
## The pictures and layout.json come from scientist-art/concepts/long-rooms/build_rooms.py.
## Room logic keeps speaking in the coordinates of the old 1860 px paintings: to() and spot()
## carry them over, so a door, a lamp and its E prompt always move together.
const DATA := preload("res://rooms/long/layout.json")
const SCREEN := 1860.
const LOOK := 170.  # the camera leads the way he faces
const PICTURES := {
	"stairs": preload("res://rooms/long/stairs.webp"), "ward": preload("res://rooms/long/ward.webp"),
	"workshop": preload("res://rooms/long/workshop.webp"), "control": preload("res://rooms/long/control.webp"),
	"power": preload("res://rooms/long/power.webp"), "holding": preload("res://rooms/long/holding.webp"),
	"morgue": preload("res://rooms/long/morgue.webp"), "vent": preload("res://rooms/long/vent.webp"),
	"lift": preload("res://rooms/long/lift.webp"), "rest": preload("res://rooms/long/rest.webp"),
	"canteen": preload("res://rooms/long/canteen.webp"), "office": preload("res://rooms/long/office.webp"),
	"chrono": preload("res://rooms/long/chrono.webp"), "chamber": preload("res://rooms/long/chamber_after.webp"),
	"echo": preload("res://rooms/long/echo.webp"), "archive": preload("res://rooms/long/archive.webp"),
	"cryo": preload("res://rooms/long/cryo.webp"),
	"escape": preload("res://rooms/long/escape.webp")}
var name := ""
var picture: Texture2D  # the painting on the wall now. One room has two.
var width := SCREEN
var floor_y := 742.
var line := 742.
var scale := 1.
var spans: Array = []
var cam := 0.

func pick(game, phase: int):
	var names := {game.STAIRS: "stairs", game.WARD: "ward", game.WORKSHOP: "workshop", game.CONTROL: "control",
		game.POWER: "power", game.HOLDING: "holding", game.MORGUE: "morgue", game.VENT: "vent", game.LIFT: "lift",
		game.REST: "rest", game.CANTEEN: "canteen", game.OFFICE: "office", game.ESCAPE: "escape",
		game.CHRONO: "chrono", game.CHAMBER: "chamber", game.ECHO: "echo",
		game.ARCHIVE: "archive", game.CRYO: "cryo"}
	name = names.get(phase,"")
	cam = 0.
	if name == "":
		width = SCREEN
		scale = 1.
		spans = []
		return
	picture = PICTURES[name]
	var room: Dictionary = DATA.data[name]
	width = room.width
	floor_y = room.floor
	line = room.line
	scale = room.scale
	spans = room.spans

func to(old: float) -> float:
	if spans.is_empty(): return old
	for span in spans:
		if old < span[1]: return span[2]+old*scale
	return spans.back()[2]+old*scale

func tall(old: float) -> float:
	return old if spans.is_empty() else floor_y+(old-line)*scale

func spot(old: Vector2) -> Vector2:
	return Vector2(to(old.x),tall(old.y))

func area(old: Rect2) -> Rect2:
	return Rect2(spot(old.position),old.size*scale)

func view() -> Rect2:
	return Rect2(cam,0,SCREEN,846)

func aim(x: float, facing: int) -> float:
	# The last scene starts from the far end of this room, so be there before he opens the gate.
	if name == "escape" and x > 1450.: return width-SCREEN
	return clampf(x+facing*LOOK-SCREEN*.5,0.,width-SCREEN)

func follow(x: float, facing: int, delta: float):
	cam = lerpf(cam,aim(x,facing),1.-exp(-3.6*delta))

func paint(canvas: Node2D, offset := Vector2.ZERO):
	canvas.draw_texture(picture,offset)
