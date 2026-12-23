extends Node2D
## Values 0..4 match BadgeView.CARDS. Other items live in their original systems.
const PHOTO = [preload("res://inventory/first.png"),preload("res://inventory/second.png")]
const NAMES := ["Г. Барсболд","О. Жаргалцэцэг","С. Мөнгөнцоож","Ү. Мишээл","У. Сундуйжав",
	"Гар төхөөрөмж","Шилэн колбо","Засварын тэмдэглэл","Гар буу","Чулуу","Туршилтын бүртгэл","Зөвшөөрлийн хуудас",
	"Шилэн колбо","Камер 03-ын хальс"]
enum { PHONE=5, FLASK, NOTE, GUN, STONE, REPORT, FORM, STORED, TAPE }
const PAPER_ID := 100  # and up: papers.gd, in the order of its TEXTS
const ORIGIN := Vector2(1150,144)
const PITCH := 90
const COLS := 6
const INK := Color("090a0bf5")
const PAPER := Color("cbc4b4")
const WHITE := Color("e1ddd3")
const MUTED := Color("aaa69e")
const RED := Color("db5143")
const RUST := Color("ab3429")
const TABS := ["ЭД ЗҮЙЛС","ҮНЭМЛЭХ","ТЭМДЭГЛЭЛ"]
var game:Node2D
var items:Array[int] = []
var tab := 0
var selected := 0
var face := FontVariation.new()
var typeface := FontVariation.new()
var rng := RandomNumberGenerator.new()

func _ready():
	game = get_parent()
	hide()
	face.base_font = ThemeDB.fallback_font
	face.spacing_glyph = 3
	typeface.base_font = ThemeDB.fallback_font
	typeface.spacing_glyph = 1
	var blur := ColorRect.new()
	blur.size = Vector2(1860,846)
	blur.show_behind_parent = true
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_mat := ShaderMaterial.new()
	shader_mat.shader = preload("res://note_blur.gdshader")
	blur.material = shader_mat
	add_child(blur)

func open():
	show()
	choose_tab(0)

func choose_tab(idx:int):
	tab = posmod(idx,3)
	selected = 0
	items.clear()
	if tab == 0:
		if game.gun_state in [game.Gun.COLLECTED, game.Gun.EQUIPPED]: items.append(GUN)
		if game.ending.taken: items.append(STONE)
		if game.glass.state == game.Glass.HELD: items.append(FLASK)
		for i in game.bag_flasks: items.append(STORED)
		if game.upper.tape and game.gun_state == game.Gun.HIDDEN: items.append(TAPE)
		if game.character == 2: items.append(PHONE)
	if tab != 2:
		items.append_array(game.badge.collected)
	if tab != 1 and game.note_read: items.append(NOTE)
	if tab != 1 and game.route.report_read: items.append(REPORT)
	if tab != 1 and game.beats.form_read: items.append(FORM)
	if tab == 2:
		# Every paper he has read stays with him.
		var ids: Array = game.papers.TEXTS.keys()
		for i in ids.size():
			if game.papers.seen.has(ids[i]): items.append(PAPER_ID+i)
	if tab == 2 and game.character == 2 and game.charged(): items.append(PHONE)
	queue_redraw()

func paper(id:int) -> String:
	return game.papers.TEXTS.keys()[id-PAPER_ID]

func title(id:int) -> String:
	return game.papers.NAMES[paper(id)] if id >= PAPER_ID else NAMES[id]

func keep_place(what:int):
	## Stay on the thing that has just changed places.
	choose_tab(tab)
	selected = maxi(0,items.find(what))

func inspect():
	if items.is_empty(): return
	var id := items[selected]
	if id >= PAPER_ID:
		hide()
		game.papers.read(paper(id))
		game.queue_redraw()
		return
	match id:
		PHONE:
			if game.charged(): game.phone.open()
		NOTE: game.note.show()
		GUN: game.toggle_gun()
		FLASK:
			if game.bag_flasks < game.BAG:
				game.store_flask()
				keep_place(STORED)
		STORED:
			if game.flask_ready():
				game.take_flask()
				keep_place(FLASK)
		TAPE: return
		FORM:
			hide()
			game.beats.joined = 6.
			game.beats.open_form()
			game.queue_redraw()
		REPORT:
			hide()
			game.route.reading = true
			game.queue_redraw()
		STONE:
			hide()
			game.ending.showing = true
			game.queue_redraw()
		_: game.badge.inspect(id)

func key(code:Key):
	match code:
		KEY_I, KEY_ESCAPE:
			hide()
			game.queue_redraw()
		KEY_Q: choose_tab(tab-1)
		KEY_E: choose_tab(tab+1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: inspect()
		KEY_RIGHT, KEY_D: move_selection(1)
		KEY_LEFT, KEY_A: move_selection(-1)
		KEY_UP, KEY_W: move_selection(-COLS)
		KEY_DOWN, KEY_S: move_selection(COLS)

func move_selection(step:int):
	if items.is_empty(): return
	if abs(step)==COLS:
		selected = clampi(selected+step,0,items.size()-1)
	else:
		selected = posmod(selected+step,items.size())
	queue_redraw()

func _unhandled_input(event:InputEvent):
	if not visible or game.badge.visible or game.note.visible or game.phone.visible: return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var p:Vector2 = get_global_transform_with_canvas().affine_inverse() * (event.position as Vector2)
	var click:bool = event is InputEventMouseButton and event.pressed
	if click and event.button_index == MOUSE_BUTTON_RIGHT:
		key(KEY_ESCAPE)
		return
	if click and event.button_index != MOUSE_BUTTON_LEFT: return
	if click and Rect2(993,30,823,60).has_point(p):
		if p.x<1070: choose_tab(tab-1)
		elif p.x>1730: choose_tab(tab+1)
		else: choose_tab(clampi(int((p.x-1070)/220),0,2))
		return
	var cell := Vector2i(((p-ORIGIN)/PITCH).floor())
	if cell.x<0 or cell.x>=COLS or cell.y<0: return
	var i:=cell.y*COLS+cell.x
	if i>=items.size(): return
	selected=i
	queue_redraw()
	if click: inspect()

func label(at:Vector2, value:String, px:=21, color:=WHITE, spaced:=false):
	draw_string(face if spaced else typeface,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func strip(box:Rect2, color:Color):
	# Uneven dry brush edges. Reset the seed each draw to keep the grain still.
	draw_rect(box,color)
	for j in 24:
		var y := rng.randf_range(box.position.y,box.end.y)
		draw_line(Vector2(box.position.x-rng.randf_range(0,18),y),Vector2(box.end.x+rng.randf_range(0,13),y),
			Color(color,.085),rng.randf_range(1,6))

func cap(at:Vector2, value:String):
	var w:=maxf(33,typeface.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+15)
	var bg:=StyleBoxFlat.new()
	bg.bg_color=PAPER
	bg.set_corner_radius_all(4)
	draw_style_box(bg,Rect2(at-Vector2(0,24),Vector2(w,33)))
	label(at+Vector2(7,0),value,20,INK)

func portrait():
	draw_set_transform(Vector2(23,68),-.046)
	draw_rect(Rect2(6,9,292,401),Color("000000aa"))
	draw_rect(Rect2(0,0,292,401),Color("b8b1a0"))
	for i in 600:
		var pt:=Vector2(rng.randf()*290,rng.randf()*398)
		draw_line(pt,pt+Vector2(rng.randf()*6,1),Color(INK,.14),1)
	draw_texture_rect_region(PHOTO[game.character-1],Rect2(13,15,266,329),Rect2(1400,48,458,566),Color(1.64,1.55,1.34))
	draw_rect(Rect2(13,15,266,329),Color("423f39"),false,2)
	label(Vector2(19,382),"ICARUS",21,Color("39352f"),true)
	draw_set_transform(Vector2.ZERO)

func item_icon(id:int,center:Vector2):
	draw_set_transform(center,-.095)
	if id < PHONE:
		draw_texture_rect_region(game.badge.CARDS[id],Rect2(-38,-23,76,46),Rect2(12,24,1097,662),Color(1.45,1.43,1.39))
	elif id==PHONE:
		draw_texture_rect_region(game.phone.HAND,Rect2(-19,-35,38,70),Rect2(164,12,549,1031))
		draw_rect(Rect2(-16,-30,32,62),Color("a39e9244"),false,1)
		draw_rect(Rect2(-9,-3,17,9),PAPER,false,1.5)
		draw_rect(Rect2(8,0,2,3),PAPER)
		draw_rect(Rect2(-7,-1,4 if game.charged() else 2,5),PAPER if game.charged() else RED)
	elif id==GUN:
		game.Pistol.draw(self,center,false)
	elif id in [REPORT,FORM] or id >= PAPER_ID:
		draw_rect(Rect2(-23,-31,46,62),Color("bdb8ab"))
		for y in range(-20,26,7): draw_line(Vector2(-16,y),Vector2(15-(y+20)%11,y),Color("4b4740"),1.6)
	elif id==STONE:
		draw_texture_rect_region(game.ending.HAND,Rect2(-35,-26,70,52),Rect2(175,160,193,143),Color(1.7,1.7,1.7))
	elif id==TAPE:
		draw_rect(Rect2(-32,-20,64,40),Color("2b2a2b"))
		draw_rect(Rect2(-32,-20,64,40),PAPER,false,1.5)
		draw_rect(Rect2(-22,-13,44,9),PAPER)
		for hub in [-13,13]: draw_circle(Vector2(hub,7),6,MUTED)
	elif id in [FLASK,STORED]:
		draw_texture_rect(game.FLASK,Rect2(-33,-41,66,86),false,Color(1.65,1.65,1.65))
	else:
		draw_texture_rect(game.note.SHEET,Rect2(-25,-34,50,68),false)
	draw_set_transform(Vector2.ZERO)

func _draw():
	rng.seed=365
	strip(Rect2(133,84,498,304),Color("101112c7"))
	portrait()
	label(Vector2(352,127),"ГАРТ",18,MUTED,true)
	var held:bool=game.glass.state==game.Glass.HELD
	label(Vector2(352,165),"Гар буу" if game.gun_state == game.Gun.EQUIPPED else ("Шилэн колбо" if held else "Хоосон"),25)
	draw_line(Vector2(352,190),Vector2(598,190),Color("a7a49a55"))
	label(Vector2(352,228),"ҮНЭМЛЭХ",18,MUTED,true)
	label(Vector2(352,265),"%02d / 05"%game.badge.collected.size(),24)
	label(Vector2(352,318),"БАЙРШИЛ",18,MUTED,true)
	var rooms={game.EXIT:"Танхим",game.STAIRS:"Шатны хонгил",game.WARD:"Ажиглалтын тасаг",
		game.CONTROL:"Хяналтын өрөө",game.WORKSHOP:"Багажийн өрөө",game.ESCAPE:"Ослын гарц",game.POWER:"Цахилгааны өрөө",
		game.HOLDING:"Байрлуулах өрөө",game.MORGUE:"Морг",game.VENT:"Агаарын хонгил",game.LIFT:"Ачааны лифт",
		game.REST:"Амралтын өрөө",game.CANTEEN:"Хоолны газар",game.OFFICE:"Ажлын өрөө",game.CHRONO:"Цагийн өрөө",
		game.CHAMBER:"Туршилтын камер",game.ECHO:"Цуурайн өрөө",
		game.ARCHIVE:"Архив",game.CRYO:"Хүйтэн хийн өрөө"}
	label(Vector2(352,354),rooms.get(game.phase,""),22)
	# What he is doing now, in the lettering of the prompts.
	var goal: Array = game.tasks.now(game)
	strip(Rect2(133,496,498,152),Color("101112c7"))
	label(Vector2(160,532),"ДААЛГАВАР",18,MUTED,true)
	draw_string(game.prompt.face,Vector2(160,572),goal[0],HORIZONTAL_ALIGNMENT_LEFT,450,24,game.prompt.TYPE)
	draw_multiline_string(game.prompt.face,Vector2(160,604),goal[1],HORIZONTAL_ALIGNMENT_LEFT,450,18,2,MUTED)
	strip(Rect2(993,30,823,60),Color("0e0f10d9"))
	cap(Vector2(1017,67),"Q")
	cap(Vector2(1752,67),"E")
	for j in 3:
		var tint:=RED if j==tab else MUTED
		var p:=Vector2(1080+220*j,60)
		if j==0:
			draw_rect(Rect2(p-Vector2(0,8),Vector2(27,19)),tint)
			draw_rect(Rect2(p+Vector2(8,-13),Vector2(11,7)),tint,false,2)
		elif j==1:
			draw_rect(Rect2(p-Vector2(0,10),Vector2(28,21)),tint,false,2)
			draw_circle(p+Vector2(8,0),4,tint)
			for y in [-3,3]: draw_line(p+Vector2(15,y),p+Vector2(24,y),tint,2)
		else:
			draw_rect(Rect2(p-Vector2(0,13),Vector2(21,26)),tint)
			for y in [-6,0,6]: draw_line(p+Vector2(4,y),p+Vector2(17,y),INK,2)
		label(p+Vector2(39,7),TABS[j],19,tint,true)
	draw_rect(Rect2(1125,122,590,320),Color("000000a0"))
	draw_rect(Rect2(1129,123,582,312),INK)
	draw_rect(Rect2(1133,127,574,304),Color("242424"),false,3)
	for x in [1166,1638]:
		draw_rect(Rect2(x,116,34,12),INK)
		draw_rect(Rect2(x,431,34,12),INK)
	for i in 18:
		var box:=Rect2(ORIGIN+Vector2(i%COLS,floori(i/6.))*PITCH,Vector2.ONE*PITCH)
		draw_rect(box,Color("111214"))
		draw_rect(box,Color("393938"),false,1.5)
		if i>=items.size():continue
		if i==selected:
			draw_rect(box.grow(-2),Color("493b344f"))
			draw_rect(box.grow(-2),PAPER,false,2)
			draw_rect(Rect2(box.position+Vector2(3,3),Vector2(6,6)),RED)
		item_icon(items[i],box.get_center())
		if items[i]==FLASK or (items[i]==GUN and game.gun_state==game.Gun.EQUIPPED):
			label(box.position+Vector2(8,82),"гарт",15,PAPER)
	strip(Rect2(1129,458,581,78),Color("08090ad9"))
	if items.is_empty():
		label(Vector2(1150,504),"Хоосон",22,MUTED)
	else:
		var id:=items[selected]
		var detail:="Enter   Үзэх"
		if id==PHONE: detail="Enter   Унших" if game.charged() else "Цэнэггүй"
		if id==GUN: detail="Enter   Халааслах" if game.gun_state == game.Gun.EQUIPPED else "Enter   Гартаа барих"
		if id==FLASK: detail="Enter   Цүнхэнд хийх" if game.bag_flasks<game.BAG else "Цүнх дүүрэн · G Шидэх"
		if id==STORED: detail="Enter   Гартаа авах" if game.flask_ready() else "Гарт колбо байна"
		if id==TAPE: detail="Хяналтын өрөөний дэлгэцэд үзнэ"
		label(Vector2(1150,490),title(id),23)
		label(Vector2(1150,519),detail,18,MUTED)
		label(Vector2(1610,492),"%02d / %02d"%[selected+1,items.size()],18,MUTED)
	cap(Vector2(1659,786),"Esc")
	label(Vector2(1727,787),"Хаах",21)
