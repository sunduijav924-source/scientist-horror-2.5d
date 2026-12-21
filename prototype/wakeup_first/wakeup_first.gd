extends "res://wakeup.gd"
## №1 wakes in the hall after №2's part (Claude, 2026-12-22).
## Frames and floor points come from Codex's approved study
## scientist-art/concepts/wakeup-first/preview.gd. The rise faces left; walk.png faces right.

const STAND = preload("res://wakeup_first/stand.png")
const RISE = preload("res://wakeup_first/rise.png")
const WALK = preload("res://walk.png")
const LIE := Vector2(466,707)  # where №1 lies and stands, and the player x after the rise
const HOLDS := [.6,.65,.26,.24,.38,.4,.28,.36,.85]
# Source crop in stand.png, floor contact x, scale.
const STAND_CROPS := [
	[Rect2i(15,250,458,235),466,.604],
	[Rect2i(448,216,414,269),461,.604],
	[Rect2i(869,228,372,258),473,.61],
	[Rect2i(36,785,409,345),498,.61],
	[Rect2i(469,727,346,405),468,.63],
	[Rect2i(881,679,307,453),454,.638],
]
static var cache := []

func _init():
	phone_check = false
	if cache.is_empty():
		build()

static func build():
	# [start time, crop, x offset from LIE, scale, texture, floor y, flip]
	var start := 0.
	var poses := [[SHEET,FIRST,462,.50],[RISE,Rect2(42,53,1980,615),459,.15]]
	var reel := STAND.get_image()
	for entry in STAND_CROPS:
		var part := reel.get_region(entry[0])
		# Clear the neighbouring head and boot where the first two crops meet.
		if poses.size() == 2: part.fill_rect(Rect2i(433,0,25,114),Color.TRANSPARENT)
		if poses.size() == 3: part.fill_rect(Rect2i(0,167,30,102),Color.TRANSPARENT)
		poses.append([ImageTexture.create_from_image(part),Rect2(Vector2.ZERO,part.get_size()),entry[1],entry[2]])
	poses.append([WALK,Rect2(0,17,543,687),466,315./687.])
	for i in poses.size():
		var p: Array = poses[i]
		cache.append([start,p[1],p[2]-LIE.x,p[3],p[0],LIE.y,-1 if i == poses.size()-1 else 1])
		start += HOLDS[i]

func finish() -> float:
	return cache.back()[0] + HOLDS.back()

func pose() -> Array:
	for i in range(cache.size()-1,0,-1):
		if time >= cache[i][0]:
			return cache[i]
	return cache[0]
