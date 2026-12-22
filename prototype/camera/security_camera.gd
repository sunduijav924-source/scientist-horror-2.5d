extends Node2D
## Adaptation of dulguun03's _video() from cinema.gd, b8f30d6.
## Seekable time is shared by the actors, the button, the tape and the OSD.

signal dismissed
signal finished

const Hall = preload("res://hall.gd")
const ACTORS = preload("res://camera/actors.png")
const STAFF = preload("res://camera/colleagues.png")
const PRESS = preload("res://camera/left_press.png")
const PRESS_FIRST := 51
const PRESS_COUNT := 34
const PRESS_SIZE := Vector2(320,336)
# Krita canvas starts at (560,48). The hand and sleeve crop begins at (270,306).
const PRESS_ORIGIN := Vector2(830,354)
const SCREEN := Rect2(0,0,1860,846)
const NIGHT := Color("060913")
const IVORY := Color("e6e4da")
var duration := 6.8
const FPS := 24.0
const SPLICES := [0.05,1.91,3.64,4.35,5.81,6.54]

# Hand placed shoe pivots keep weight on the floor across unequal drawings.
enum { WAIT, PUSH, STRIDE, PASSING, BRACE = 6, STUMBLE = 7 }
const PIVOTS := [
	Vector2(184,477), Vector2(511,477), Vector2(959,477), Vector2(1313,477),
	Vector2(168,993), Vector2(531,993), Vector2(918,993), Vector2(1328,993)
]
# Rows follow Hall.TEAM_MEMBERS. Each column has a distinct silhouette.
const STAFF_X := [183,1370,1680,387,1117]
const STAFF_SCALE := [.65,.63,.64,.69,.69]
const STAFF_CUTS := [0,315,606,903,1187,1536]
const STAFF_FEET := [Vector2(155,517),Vector2(473,517),Vector2(766,517),Vector2(1045,517),Vector2(1350,520)]
const FLINCH_FEET := [Vector2(163,989),Vector2(477,989),Vector2(751,989),Vector2(1040,989),Vector2(1335,989)]

var clock := 0.0
var playing := true
var embedded := false
var zoom := 1.0
var shift := Vector2.ZERO
var background := Node2D.new()
@onready var tape: ShaderMaterial = $Recording.material

func _ready():
	background.show_behind_parent = true
	add_child(background)
	var wall := Sprite2D.new()
	wall.centered = false
	wall.texture = Hall.ROOM
	background.add_child(wall)
	var door := preload("res://security_door.gd").new()
	background.add_child(door)
	door.show_behind_parent = false
	if embedded:
		var controls := Label.new()
		controls.position = Vector2(0,788)
		controls.size.x = SCREEN.size.x
		controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		controls.text = "Space   Түр зогсоох / Үргэлжлүүлэх       ← →   Кадр       R   Дахин үзэх       Esc   Буцах"
		controls.add_theme_font_size_override("font_size",22)
		controls.add_theme_color_override("font_color",Color("bac3c9"))
		controls.add_theme_constant_override("outline_size",6)
		add_child(controls)
	seek(0.0)

func _process(delta):
	if playing:
		if embedded and clock + delta >= duration:
			finished.emit()
			dismissed.emit()
		else:
			seek(fmod(clock + delta,duration))

func _unhandled_key_input(event: InputEvent):
	if not event.pressed:
		return
	if embedded:
		get_viewport().set_input_as_handled()
	match event.physical_keycode:
		KEY_SPACE:
			if not event.echo:
				playing = not playing
		KEY_R:
			seek(0.0)
			playing = true
		KEY_LEFT, KEY_RIGHT:
			playing = false
			var step := 1 if event.physical_keycode == KEY_RIGHT else -1
			seek((floorf(clock*FPS+.001)+step)/FPS)
		KEY_ESCAPE:
			if embedded:
				dismissed.emit()
			else:
				get_tree().quit()

func _press_index() -> int:
	return clampi(floori(clock*FPS+.00001)-PRESS_FIRST,0,PRESS_COUNT-1)

func _press_region() -> Rect2:
	var i := _press_index()
	return Rect2(Vector2(i%6,floori(i/6.0))*PRESS_SIZE,PRESS_SIZE)

func seek(seconds: float):
	clock = clampf(seconds,0,duration)
	var inset := clock > 2.12 and clock < 3.57
	var focus := Vector2(892,510) if inset else SCREEN.get_center()
	zoom = 2.54 if inset else 1.0
	var jolt := .22 if inset else .45
	shift = SCREEN.get_center() - focus*zoom + Vector2(sin(196*clock),cos(129*clock))*jolt
	background.position = shift
	background.scale = Vector2.ONE*zoom
	var damage := 0.0
	for splice in SPLICES:
		damage = maxf(damage,1.0-smoothstep(.035,.16,absf(clock-splice)))
	tape.set_shader_parameter("clock",clock)
	tape.set_shader_parameter("damage",damage)
	tape.set_shader_parameter("exposure",smoothstep(0,.33,clock)*(1.-smoothstep(6.29,duration,clock)))
	queue_redraw()

func _world():
	draw_set_transform(shift,0,Vector2.ONE*zoom)

func _glow(point: Vector2, radius: float, color: Color, strength: float):
	for i in range(32,0,-1):
		var ratio := float(i)/32
		draw_circle(point,radius*ratio,Color(color,0.095*strength*(1-ratio)))

func _shadow(feet: Vector2, width: float):
	draw_set_transform(shift + feet*zoom,0,Vector2(width,8)*zoom)
	draw_circle(Vector2.ZERO,1,Color(NIGHT,.87))
	_world()

func _cel(sheet: Texture2D, region: Rect2, pivot: Vector2, feet: Vector2, scale_xy: Vector2, light: float):
	_shadow(feet,58)
	draw_set_transform(shift+feet*zoom,0,scale_xy*zoom)
	draw_texture_rect_region(sheet,Rect2(region.position-pivot,region.size),region,Color(light,light,light))
	_world()

func _actor(cel: int, x: float, facing := 1, light := 1.24):
	var region := Rect2(cel%4*384,512 if cel>=4 else 0,384,512)
	_cel(ACTORS,region,PIVOTS[cel],Vector2(x,742),Vector2(facing,1)*(.717 if cel<4 else .695),light)

func _team(i: int, t: float):
	var member: Array = Hall.TEAM_MEMBERS[i]
	var anchor: Vector2 = member[1]
	# This take places the ponytailed researcher by the other jamb.
	if i == 1:
		anchor.x = 1285
	elif i == 2:
		anchor.x = 1660
	var collapse := t-3.93-i*.062
	if collapse < .25:
		var recoil := collapse > -.37
		var c: int = member[3]
		var region := Rect2(STAFF_CUTS[c],538 if recoil else 0,STAFF_CUTS[c+1]-STAFF_CUTS[c],486 if recoil else 538)
		var pivot: Vector2 = FLINCH_FEET[c] if recoil else STAFF_FEET[c]
		var feet := Vector2(STAFF_X[i],anchor.y)
		var light: float = [.87,1.17,.94,1.04,1.19][i]
		_cel(STAFF,region,pivot,feet,Vector2(-1 if c==1 else 1,1)*STAFF_SCALE[i],light)
	else:
		var cell: Rect2 = member[0]
		var width: float = member[2]
		var height := cell.size.y*width/cell.size.x
		_shadow(anchor,width*.52)
		draw_texture_rect_region(Hall.TEAM,Rect2(anchor-Vector2(width*.5,height),Vector2(width,height)),cell)

func _glass():
	# An open edge on the right leaves a clear sightline to the shove.
	draw_rect(Rect2(467,0,240,735),Color(.15,.3,.43,.10))
	draw_line(Vector2(468,0),Vector2(465,738),NIGHT,13)
	draw_line(Vector2(474,175),Vector2(471,604),Color("455262"),2)
	draw_line(Vector2(707,0),Vector2(705,735),Color("61768a",.42),2)
	draw_line(Vector2(705,143),Vector2(705,364),Color("b8cede",.34),2)
	draw_line(Vector2(466,228),Vector2(707,226),NIGHT,9)
	draw_line(Vector2(466,730),Vector2(708,728),NIGHT,14)
	draw_line(Vector2(489,724),Vector2(659,723),Color("697786"),2)
	for y in [217,708]:
		draw_rect(Rect2(693,y,22,25),NIGHT)
		draw_line(Vector2(695,y+2),Vector2(710,y+1),Color("697786"),2)
	draw_colored_polygon(PackedVector2Array([Vector2(473,421),Vector2(634,233),
		Vector2(671,232),Vector2(566,342),Vector2(592,307),Vector2(473,442)]),Color(IVORY,.085))
	draw_line(Vector2(554,390),Vector2(629,306),Color(IVORY,.09),4,true)

# The button travels into its housing along the horizontal axis.
const FOOT := Vector2(869,742)
const COAT := Color(1.24,1.24,1.24)
const INK := Color("06070b")
const BUTTON_FACE := Vector2(970,518)
const TRAVEL := 5.0
const CONTACT := 2.72
const RELEASE := 3.38

func _travel(t: float) -> float:
	return TRAVEL*smoothstep(CONTACT,2.96,t)*(1.-smoothstep(3.24,RELEASE,t))

func _button(t: float):
	# Recessed steel bezel and rubber plunger, viewed in profile.
	draw_rect(Rect2(972,461,61,128),INK)
	draw_texture_rect_region(Hall.ROOM,Rect2(976,465,53,119),Rect2(1129,127,135,127),Color(1.23,1.23,1.23))
	draw_line(Vector2(977,466),Vector2(1015,465),Color("746f68"),2)
	for bolt in [Vector2(982,473),Vector2(1023,473),Vector2(982,576),Vector2(1023,576)]:
		draw_circle(bolt,3,INK)
		draw_line(bolt-Vector2(2,-1),bolt+Vector2(2,-1),Color("5f5e5b"),1.5)
	draw_set_transform(shift+BUTTON_FACE*zoom,0,Vector2.ONE*zoom)
	draw_rect(Rect2(9,-15,14,30),INK)
	draw_rect(Rect2(10,-13,11,26),Color("343641"))
	draw_rect(Rect2(10,-9,11,19),Color("1a1c24"))
	draw_line(Vector2(10,-13),Vector2(20,-13),Color("87857e"),1.4,true)
	draw_line(Vector2(10,12),Vector2(19,12),Color("54545a"),1.2,true)
	draw_rect(Rect2(8,-12,4,24),INK)
	var depth := _travel(t)
	draw_rect(Rect2(depth+2,-7.5,9-depth,15),INK)
	draw_line(Vector2(depth+2,-7),Vector2(10,-7),Color("888988"),1.1,true)
	# The front of the circular cap stays tangent to the fingertip.
	draw_set_transform(shift+(BUTTON_FACE+Vector2(depth+2.5,0))*zoom,0,Vector2(1./3.,1.)*zoom)
	draw_circle(Vector2.ZERO,7.5,Color("090a0f"),true,-1,true)
	draw_arc(Vector2.ZERO,7.5,2.36,5.07,24,Color("969590"),1.25,true)
	draw_circle(Vector2.ZERO,5.5,Color("20232b"))
	draw_set_transform(shift+BUTTON_FACE*zoom,0,Vector2.ONE*zoom)
	# The telltale latches at the end of the stroke, independent of release.
	var lit := smoothstep(2.94,3.00,t)
	draw_rect(Rect2(17,-29,15,8),INK)
	draw_rect(Rect2(19,-27,11,4),Color("333944").lerp(Color("ffe3a5"),lit))
	_glow(Vector2(24,-25),22,Color("ffe1ab"),lit*.58)
	_world()

# Use the same painted palm and knuckles as the other hand in WAIT.
# The resting fingers end at the first bend. Extend just the index.
const BODY_SCALE := .717
const WRIST := Vector2(-26,6)

# Match the resting arm proportions, with the far forearm slightly foreshortened.
const UPPER := 49.
const LOWER := 45.
const PRESS_ANGLE := -.07
const LIFT := 2.07
const HIP := FOOT+Vector2(0,-178*BODY_SCALE)
const SHOULDER_OFFSET := Vector2(8,-162*BODY_SCALE)

class LeftArm:
	var lean: float
	var shoulder: Vector2
	var elbow: Vector2
	var wrist: Vector2
	var angle: float
	var tip: Vector2
	var curl: float

func _left_arm(t: float) -> LeftArm:
	var arm := LeftArm.new()
	var lift := smoothstep(LIFT,CONTACT,t)
	var lower := smoothstep(RELEASE,3.88,t)
	var depth := _travel(t)
	var contact_lean := .04+.006*depth
	arm.lean = contact_lean*lift*(1.-lower)
	arm.shoulder = HIP+SHOULDER_OFFSET.rotated(arm.lean)

	# Solve only the contact pose. Rotate toward it from the hanging pose
	# so the elbow moves forward throughout the lift and the sleeve stays rigid.
	var target_shoulder := HIP+SHOULDER_OFFSET.rotated(contact_lean)
	var target_wrist := BUTTON_FACE+Vector2(depth,0)+WRIST.rotated(PRESS_ANGLE)
	var delta := target_wrist-target_shoulder
	var bend := acos(clampf((delta.length_squared()+UPPER*UPPER-LOWER*LOWER)/(2.*delta.length()*UPPER),-1.,1.))
	var upper_angle := delta.angle()+bend
	var forearm_angle := (delta-Vector2.from_angle(upper_angle)*UPPER).angle()
	var raise := smoothstep(LIFT,2.64,t)
	var relax := smoothstep(RELEASE+.08,3.88,t)
	arm.elbow = arm.shoulder+Vector2.from_angle(lerpf(1.53,upper_angle,lift*lift*(1.-lower)))*UPPER
	arm.wrist = arm.elbow+Vector2.from_angle(lerpf(1.32,forearm_angle,raise*(1.-.68*relax)))*LOWER
	arm.angle = lerpf(1.25,PRESS_ANGLE,raise*(1.-.55*relax))
	arm.curl = 1.-smoothstep(2.30,2.57,t)*(1.-relax)
	arm.tip = arm.wrist-WRIST.rotated(arm.angle)
	return arm

func _hand(arm: LeftArm):
	draw_set_transform(shift+arm.tip*zoom,arm.angle,Vector2.ONE*zoom)
	# From this side we see the palm of the left hand. Fold the far fingers
	# back under the index, from the little finger toward the middle one.
	for i in [2,1,0]:
		var root := Vector2(-11.8-i*2.6, .7+i*1.8)
		var joint := root+Vector2(4.7-i*.38,5.2)
		var end := joint+Vector2(-4.1,1.9)
		var fold := PackedVector2Array([root,joint,end])
		draw_polyline(fold,Color("241f27"),4.2,true)
		draw_polyline(fold,Color("5c5556"),2.8,true)
		draw_line(root,joint,Color("928a82"),1.8,true)
		draw_line(root+Vector2(-1,1.5),joint+Vector2(-1,1),Color("302c31"),.95,true)
	# Only take the palm from the resting cel, leaving its straight fingers out.
	var cut := PackedVector2Array([Vector2(191,279),Vector2(207,272),Vector2(214,286),
		Vector2(213,294),Vector2(206,296),Vector2(201,291),Vector2(191,291)])
	var uv := PackedVector2Array()
	for i in cut.size():
		uv.append(cut[i]/ACTORS.get_size())
		var d := cut[i]-Vector2(210,312)
		cut[i] = Vector2(d.y,-d.x)*BODY_SCALE
	draw_polygon(cut,PackedColorArray([Color(.98,.98,.98)]),uv,ACTORS)
	draw_colored_polygon(PackedVector2Array([Vector2(-23,5),Vector2(-16,2),Vector2(-11,4),
		Vector2(-14,6),Vector2(-18,6),Vector2(-22,10)]),Color("605a59"))
	# Relax the fingertip alongside the other fingers until the wrist comes up.
	var joint := Vector2(-6,0)
	var angle := arm.curl*1.29
	var normal := Vector2.DOWN.rotated(angle*.5)
	var finger := PackedVector2Array([Vector2(-19,2),Vector2(-14,-1.7),joint-normal*1.8,
		joint+Vector2(5,-1.1).rotated(angle),joint+Vector2(6,-.3).rotated(angle),
		joint+Vector2(5.6,.8).rotated(angle),joint+normal*1.1,Vector2(-13,2.4)])
	# Narrow ink shadow where the near index crosses the folded fingers.
	# Split the stroke at the joint so the taper follows the curling fingertip.
	var crease := finger[6]+normal*1.18
	draw_colored_polygon(PackedVector2Array([Vector2(-17,3),finger[7],finger[6],crease,
		Vector2(-12,4.05),Vector2(-14.5,3.65)]),INK)
	draw_colored_polygon(PackedVector2Array([finger[6],finger[5],crease]),INK)
	draw_colored_polygon(finger,Color("9d9691"))
	_world()

func _sleeve(arm: LeftArm):
	# Use the painted folds and cuff from the outstretched left sleeve.
	# Atlas pivots run from shoulder to elbow (72 px) and elbow to cuff (67 px).
	var shade := Color(1.05,1.05,1.05)
	draw_set_transform(shift+arm.shoulder*zoom,(arm.elbow-arm.shoulder).angle()+.065,Vector2(UPPER/72.,.69)*zoom)
	draw_texture_rect_region(ACTORS,Rect2(-6,-36,89,67),Rect2(196,598,89,67),shade)
	draw_set_transform(shift+arm.elbow*zoom,(arm.wrist-arm.elbow).angle()+.06,Vector2(LOWER/67.,.69)*zoom)
	draw_texture_rect_region(ACTORS,Rect2(-11,-36,79,66),Rect2(236,596,79,66),shade)
	_world()

func _operate(t: float):
	var arm := _left_arm(t)
	_shadow(FOOT,58)
	if zoom > 1.0:
		# The cut-in has its own hand-drawn folds. Play both Krita layers
		# together underneath the resting arm and above the moving button.
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(PRESS,Rect2(PRESS_ORIGIN,PRESS_SIZE),_press_region())
	else:
		_hand(arm)
		_sleeve(arm)
	# Draw the original resting right arm and coat in front of the left arm.
	draw_set_transform(shift+FOOT*zoom,0,Vector2.ONE*zoom*BODY_SCALE)
	draw_texture_rect_region(ACTORS,Rect2(-70,-186,145,192),Rect2(114,291,145,192),COAT)
	draw_set_transform(shift+HIP*zoom,arm.lean,Vector2.ONE*zoom*BODY_SCALE)
	draw_texture_rect_region(ACTORS,Rect2(-70,-298,145,312),Rect2(114,1,145,312),COAT)
	_world()

func _video():
	var t := floorf(clock*12)/12
	_world()
	_glow(Vector2(550,480),348,Color("91b4d5"),.21)
	_glow(Vector2(1194,493),460,Color("ffda98"),.17)
	for i in 3:
		_team(i,t)
	var pushed := smoothstep(.89,1.51,t)
	if (t>=.92 and t<1.62) or (t>=3.83 and t<4.8):
		_actor(STUMBLE,657-88*pushed)
	else:
		_cel(Hall.WALK,Rect2(0,17,543,687),Vector2(271,704),Vector2(657-88*pushed,742),Vector2.ONE*(315./687.),1.38)
	_glass()
	# Keep the button and torso on the same exposure as the Krita cel.
	var press_time := (PRESS_FIRST+_press_index())/FPS if zoom>1.0 else clock
	_button(press_time)
	if t < .84:
		_actor(WAIT,827,-1)
	elif t < 1.58:
		_actor(PUSH,789-79*pushed,-1)
	elif clock < 2.04:
		var stride := int((t-1.58)*8)
		_actor([WAIT,PASSING,STRIDE,PASSING][stride],lerpf(710,FOOT.x,smoothstep(1.58,2.05,t)))
	elif clock < 3.94:
		_operate(press_time)
	elif t < 4.86:
		_actor(BRACE,lerpf(FOOT.x+12,821,smoothstep(3.94,4.32,t)))
	else:
		_actor(WAIT,821,-1)
	for i in [3,4]:
		_team(i,t)
	if clock>3.5:
		_glow(Vector2(1194,493),635,IVORY,smoothstep(3.51,3.85,clock)*(1.-smoothstep(4.0,4.62,clock)))
	draw_set_transform(Vector2.ZERO)
	var flash := smoothstep(3.72,3.99,clock)*(1.-smoothstep(4.16,4.49,clock))
	draw_rect(SCREEN,Color(IVORY,flash*.91))
	if clock > 4.20:
		draw_rect(SCREEN,Color(NIGHT,.46*(1.-smoothstep(4.4,5.45,clock))))
	# A torn section of tape hides the exact moment of the collapse.
	for splice in SPLICES:
		if absf(clock-splice)<.085:
			for i in 23:
				var y := fposmod(sin(i*53+t*180)*1784,828)
				draw_rect(Rect2(i%3*42,y,1860,i%4+1),Color(IVORY,.07+i%3*.065))
			draw_rect(Rect2(0,242+sin(80*t)*170,1860,59),Color(NIGHT,.52))
	if fmod(clock,1)<.72:
		draw_circle(Vector2(84,74),9,Color("ff4936"))
	var f := floori(clock*FPS+.00001)
	_stamp(111,"КАМЕР   03")
	_stamp(1556,"02:17:%02d:%02d"%[17+floori(float(f)/FPS),f%24])

func _stamp(x: int, text: String):
	for i in text.length():
		var at := Vector2(x+i*20,85)
		draw_string(ThemeDB.fallback_font,at+Vector2(2,2),text[i],HORIZONTAL_ALIGNMENT_LEFT,-1,29,NIGHT)
		draw_string(ThemeDB.fallback_font,at,text[i],HORIZONTAL_ALIGNMENT_LEFT,-1,29,IVORY)

func _draw():
	_video()
