extends Node2D
## Esc opens this instead of closing the game (Claude, 2026-12-23).
## Loading is the player's own way out of a hopeless spot, so it is always offered.
var game: Node2D

func _ready():
	game = get_parent()
	hide()

func open():
	show()
	queue_redraw()

func pages() -> bool:
	## In these moments the room does not listen to a page's keys, so an open one could
	## never be closed: the ending, crawling under the bed, the lift, the time stairs.
	return not (game.phase == game.FINALE or game.lower.entering_bed() or game.lower.gate >= 0.
		or game.lift_scene.visible or game.time_stairs.visible)

func key(code: Key):
	if code in [KEY_M,KEY_N] and not pages(): return
	match code:
		KEY_ESCAPE, KEY_E:
			hide()
		KEY_L:
			hide()
			game.resume_or_restart()
		KEY_M:
			hide()
			game.map.open()
		KEY_N:
			hide()
			game.recall.open_list()
		KEY_Q:
			get_tree().quit()

func _draw():
	draw_rect(Rect2(0,0,1860,846), Color("050713dc"))
	game.write_on(self, 330, "Түр зогссон", 42, game.PALE)
	game.write_on(self, 425, "Esc   Үргэлжлүүлэх", 27, game.AMBER)
	game.write_on(self, 477, game.retry_text("L"), 27, game.AMBER)
	if pages(): game.write_on(self, 581, "M   Газрын зураг          N   Ой санамж", 27, Color(game.PALE,.8))
	game.write_on(self, 529, "Q   Тоглоомоос гарах", 27, game.AMBER)
	game.write_on(self, 650, "Хадгалаагүй явц алдагдана", 20, Color(game.PALE,.6))
