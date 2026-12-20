extends Node2D

const SHEET = preload("res://maintenance_note.png")
const CENTRE := Vector2(930,388)
const ANGLE := -0.023

func _ready():
	hide()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var blur := ColorRect.new()
	blur.size = Vector2(1860,846)
	blur.show_behind_parent = true
	var material_blur := ShaderMaterial.new()
	material_blur.shader = preload("res://note_blur.gdshader")
	blur.material = material_blur
	add_child(blur)
	var close_prompt := preload("res://action_prompt.gd").new()
	add_child(close_prompt)
	close_prompt.show_at(Vector2(889,783),"Хаах","Esc")

func _draw():
	var ratio := 716.0 / SHEET.get_height()
	var area := Rect2(-SHEET.get_size() * .5, SHEET.get_size())
	# A soft drop shadow follows the folded edges of the sheet.
	for i in range(14,0,-1):
		draw_set_transform(CENTRE+Vector2(4,10+i),ANGLE,Vector2.ONE*ratio*(1.+i*.003))
		draw_texture_rect(SHEET,area,false,Color(0,0,0,.07))
	draw_set_transform(CENTRE,ANGLE,Vector2.ONE*ratio)
	draw_texture_rect(SHEET,area,false)
