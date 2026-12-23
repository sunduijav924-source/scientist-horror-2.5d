extends Node2D
## What to do and why (Claude, 2026-12-23). The goal follows from the state of the story, so
## it cannot fall out of step with it. A new goal shows itself small at the top, in the grey
## letters of the E prompts, and goes. The bag (I) keeps the present one, Tab the whole list.
var history := {1: [], 2: []}
var fresh := 0.
var held := false

func reset():
	history = {1: [], 2: []}
	fresh = 0.
	queue_redraw()

func begin_first():
	history[1] = []

func current(g) -> Array:
	if g.character == 2:
		if g.phase == g.EXIT:
			if g.door.state != g.door.OPEN:
				return ["Танхимаас гар","Утас тань асахгүй. Энд юу болсныг санахгүй байна."] if g.badge.collected.is_empty() \
					else ["Уншигчид зөв үнэмлэх уншуул","Хаалганы дэргэдэх хуудсанд хэнийх хэрэгтэйг бичжээ."]
			return ["Утсаа цэнэглэх газар ол","Санамж тань утсанд бий."]
		if g.phase == g.STAIRS: return ["Утсаа цэнэглэх газар ол","Санамж тань утсанд бий."]
		if g.phase == g.WARD: return ["Тасгаар чимээгүй өнгөр","Тэр муу хардаг ч бүхнийг сонсдог."]
		if g.phase == g.WORKSHOP and not g.lower.unlocked:
			if not g.charged(): return ["Утсаа цэнэглэ","Санамж тань утсанд бий."]
			if not g.phone.done(): return ["Утсан дахь тэмдэглэлээ унш","Та яагаад энд ирснээ мэдэх ёстой."]
			return ["Баруун хаалганы түгжээг тайл","Чулуу үлдвэл бүх зүйл давтагдана."]
		if g.phase == g.HOLDING and not g.lower.present:
			if g.photo.solved: return ["Эвлүүлсэн зургаа дахин хар","Зураг дэрэн доор хэвээр байна."]
			if g.papers.seen.has("letter"): return ["Зургийг эвлүүл","Дэрэн доор урагдсан зураг байна."]
			return ["Орны дэргэдэх захиаг унш","Энд хэн байсан юм бол?"]
		if g.phase == g.CHAMBER:
			if g.chamber.tuned: return ["Цагиргаар нэвтэрч гар","Хар тугалган хаалт дэлбэрэлтийн дараа л онгорхой."]
			if g.chamber.past or g.chamber.holding: return ["Хоёр дахь цагиргийг асаа","Ламп нь эхний цагирагтай нэг хэмнэлтэй цохих ёстой."]
			return ["Нүхний нөгөө талд гар","Гүүр нурсан. Цагираг нь ажилласаар байна."]
		if g.phase == g.CRYO:
			if g.cryo.solved: return ["Лифтээр дээш гар","Тоормос суларсан."]
			return ["Лифтний тоормосыг сулла","Хоёр саванд тэнцүү дөрөв байх ёстой."]
		if g.phase == g.LIFT: return ["Лифтээр зугт","Тэр ойртож байна."]
		if g.phase == g.VENT: return ["Гүй","Тэр ойртож байна."]
		return ["Танхимд буцах өөр зам ол","Чулуу үлдвэл бүх зүйл давтагдана."]
	if g.ending.taken and g.phase == g.ECHO: return ["Цуурайгаараа хаалга онгойлго","Зургаан секундийн өмнөх алхам тань араас ирнэ."]
	if g.ending.taken: return ["Гадагш гар","Та үүнийг засна."]
	if g.duel.finished(): return ["Чулууг ав","Багийнхан тань энд хэвтсээр байна."]
	if g.gun_state != g.Gun.HIDDEN:
		return ["Танхимд буцаж, түүний бууг ол","Багийнхныг тань тэр буудсан."] if g.gun_state == g.Gun.ON_FLOOR \
			else ["Түүнтэй нүүр тул","Багийнхныг тань тэр буудсан."]
	if g.upper.tape and g.phase == g.CONTROL and not g.deck.cued: return ["Хальсыг ослын минут руу эргүүл","Долоо дахь хүн хэзээ орж ирсэн бэ? Камерын цаг зөрдөг."]
	if g.upper.tape: return ["Хальсыг хяналтын өрөөнд үз","Камер 03 танхим руу харсан."]
	if g.phase == g.CHRONO and not g.chrono.solved: return ["Гурван дүүжинг эх цагтай тааруул","Архивын хаалга цаг зөрсөн үед нээгдэхгүй."]
	if g.phase == g.ARCHIVE and not g.archive.solved: return ["Тавуулангийнх нь байрыг сэргээ","Ажлын өрөөний түгжээ самбартай холбоотой."]
	if g.upper.visited: return ["Камер 03-ын хальсыг ол","Сүүлчийн өдөр хэн орж ирснийг мэдэх ёстой."]
	if g.route.power: return ["Дээд давхарт гар","Хаалга тэжээлтэй болсон. " + ("Архивын үнэмлэх надад бий." if g.route.has_card(g) else "Одоо архивын үнэмлэх л хэрэгтэй.")]
	if g.route.tried: return ["Дээд давхарт тэжээл залга","Архивын хаалга тэжээлгүй. Цахилгааны өрөө тасгийн цаана."]
	if g.phase == g.EXIT and not g.recall.knows("order"):
		return ["Энд юу болсныг сана","Багийнхан тань амь үрэгджээ. Ширээн дээр албан бичиг байна."]
	return ["Дээд давхрын архивт хүр","Юу болсныг бүрэн санахгүй байна. Камер бүгдийг бичсэн."]

func advance(g, delta: float):
	fresh = maxf(0.,fresh-delta)
	if g.intro or g.phase in [g.CAUGHT,g.FINALE,g.END]: return
	var goal: Array = current(g)
	var list: Array = history[g.character]
	if not list.is_empty() and list.back()[0] == goal[0]: return
	for i in list.size():
		if list[i][0] == goal[0]:
			# Walking back to an earlier room must not tick off anything new.
			history[g.character] = list.slice(0,i+1)
			queue_redraw()
			return
	list.append(goal)
	fresh = 4.5
	queue_redraw()

func now(g) -> Array:
	## The goal and its reason, for the bag.
	var list: Array = history[g.character]
	return current(g) if list.is_empty() else list.back()

func refresh(show_list: bool):
	if show_list != held or fresh > 0.:
		held = show_list
		queue_redraw()

func _draw():
	var g = get_parent()
	var list: Array = history[g.character]
	if list.is_empty() or g.time_stairs.visible: return
	var font: Font = g.prompt.face
	if held:
		var from := maxi(0,list.size()-7)
		var tall := 148.+(list.size()-from)*40.
		draw_rect(Rect2(44,112,740,tall),Color("080a12e6"))
		draw_rect(Rect2(44,112,4,tall),Color("d9a765"))
		draw_string(font,Vector2(76,152),"ДААЛГАВАР",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("aaa69e"))
		for i in range(from,list.size()):
			var last := i == list.size()-1
			var y := 194.+(i-from)*40.
			if last: draw_circle(Vector2(84,y-8),5.,Color("ffcd86"))
			else: draw_polyline(PackedVector2Array([Vector2(77,y-8),Vector2(82,y-3),Vector2(91,y-15)]),Color("6f8a78"),2.5,true)
			draw_string(font,Vector2(106,y),list[i][0],HORIZONTAL_ALIGNMENT_LEFT,560,24 if last else 21,g.prompt.TYPE if last else Color(g.prompt.TYPE,.45))
		draw_string(font,Vector2(106,194+(list.size()-from)*40-6),list.back()[1],HORIZONTAL_ALIGNMENT_LEFT,665,18,Color("aaa69e"))
		draw_string(font,Vector2(76,112+tall-18),"M   Газрын зураг       N   Ой санамж       I   Эд зүйлс",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("aaa69e"))
	elif fresh > 0.:
		var alpha := smoothstep(0.,.7,fresh)*(1.-smoothstep(4.,4.5,fresh))
		draw_string_outline(font,Vector2(0,32),list.back()[0],HORIZONTAL_ALIGNMENT_CENTER,1860,22,5,Color("070910",.8*alpha))
		draw_string(font,Vector2(0,32),list.back()[0],HORIZONTAL_ALIGNMENT_CENTER,1860,22,Color(g.prompt.TYPE,.93*alpha))
