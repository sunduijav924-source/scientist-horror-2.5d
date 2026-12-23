extends ColorRect
## Keep the original 3:2 shot centred in the hall's wider viewport.
var movie := VideoStreamPlayer.new()

func _ready():
	hide()
	color = Color.BLACK
	size = Vector2(1860,846)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	movie.expand = true
	movie.size = Vector2(1269,846)
	movie.position = (size-movie.size)*.5
	movie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	movie.stream = preload("res://wakeup_first/lift.ogv")
	add_child(movie)
	movie.finished.connect(finish)
	var game = get_parent()
	for panel in [game.pause,game.map,game.recall]:
		panel.visibility_changed.connect(sync_pause)

func sync_pause():
	if not visible: return
	var game = get_parent()
	movie.paused = game.pause.visible or game.map.visible or game.recall.visible

func start(from := 0.):
	## The gate has just been shut in the room, so the movie skips its own.
	show()
	movie.play()
	if from > 0.: movie.stream_position = from
	sync_pause()

func cancel():
	if not visible: return
	hide()
	movie.stop()
	movie.paused = false

func finish():
	var game = get_parent()
	if visible and game.phase == game.LIFT and game.lower.gate >= 1.4:
		game.begin_first()
