extends Node2D
## A spoken line, in the same place and size as the last words of the game.
var text := ""
var time := 0.
var length := 0.

func say(line: String, seconds := 3.6):
	text = line
	time = 0.
	length = seconds
	queue_redraw()

func clear():
	length = 0.
	queue_redraw()

func advance(delta: float):
	if time < length:
		time += delta
		queue_redraw()

func _draw():
	if time >= length: return
	var alpha := smoothstep(0., .4, time)*(1.-smoothstep(length-.5, length, time))
	var font: Font = get_parent().prompt.face  # one hand for everything that is written over the picture
	draw_string_outline(font,Vector2(0,804),text,HORIZONTAL_ALIGNMENT_CENTER,1860,32,8,Color(.02,.025,.04,.85*alpha))
	draw_string(font,Vector2(0,804),text,HORIZONTAL_ALIGNMENT_CENTER,1860,32,Color("e0e9f4",alpha))
