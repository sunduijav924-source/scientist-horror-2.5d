extends Node2D
## F6 motion study. The same continuous clock drives the feet, recoil and glass.
const ROOM = preload("res://ward/room.png")
const FLASK = preload("res://flask.png")
const DURATION := 8.0
const BREAK := 4.1
const GROUND := 714.0
const INK := Color("090a10")
const BLACK := Color("06070c")
const SHIRT := Color("303441")
const CLOTH := Color("1b1e29")
const SKIN := Color("575660")
const SHADE := Color("292833")
const BAND := Color("a2b0c5")
# Each ankle travels only between lift and contact. Rows are
# [lift time, landing time, planted x, toe lift, final orientation].
const NEAR := [[0.,0.,1200.,0.,-1.],[1.05,1.72,1045.,28.,-1.],[2.58,3.24,775.,34.,-1.],
	[4.69,5.08,679.,27.,1.],[5.33,5.74,988.,93.,1.],[5.91,6.32,1320.,86.,1.],[6.58,6.96,1395.,36.,1.]]
const FAR := [[0.,0.,1143.,0.,-1.],[1.79,2.49,906.,25.,-1.],[3.30,4.03,615.,33.,-1.],
	[4.91,5.24,580.,16.,1.],[5.26,5.49,819.,60.,1.],[5.63,6.03,1160.,95.,1.],[6.22,6.61,1460.,68.,1.]]
# Horizontal weight transfer, independent of swing-foot interpolation.
const ROOT := [[0.,1170.],[.85,1170.],[1.35,1142.],[2.11,1047.],[2.86,908.],[3.62,774.],[4.16,684.],
	[4.43,676.],[4.78,690.],[5.09,623.],[5.26,650.],[5.74,937.],[6.32,1286.],[6.58,1415.],[6.79,1446.],[7.2,1419.],[8.,1426.]]
var clock := 0.
var playing := true
var slow := false

func _ready():
	var grain := ColorRect.new()
	grain.size = Vector2(1860,846)
	grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://ward/ink.gdshader")
	grain.material = ink
	add_child(grain)

func _process(delta):
	if playing:
		seek(clock+delta*(.25 if slow else 1.))
		if clock>=DURATION:
			playing=false

func seek(t:float):
	clock=clampf(t,0,DURATION)
	queue_redraw()

func _unhandled_key_input(event:InputEvent):
	if not event.pressed: return
	match event.physical_keycode:
		KEY_SPACE:
			if clock>=DURATION: seek(0)
			playing = not playing
		KEY_S: slow = not slow
		KEY_R:
			seek(0)
			playing=true
		KEY_LEFT,KEY_RIGHT:
			playing=false
			seek(clock+(1. if event.physical_keycode==KEY_RIGHT else -1.)/60.)

func root_x(t:float) -> float:
	for i in range(1,ROOT.size()):
		var b=ROOT[i]
		if t>b[0]: continue
		var a=ROOT[i-1]
		var prev=ROOT[maxi(0,i-2)]
		var after=ROOT[mini(i+1,ROOT.size()-1)]
		var dt:float=b[0]-a[0]
		var u:float=(t-a[0])/dt
		var v0:float=(b[1]-prev[1])/(b[0]-prev[0])
		var v1:float=(after[1]-a[1])/(after[0]-a[0])
		return lerpf(a[1],b[1],u*u*(3-2*u))+dt*u*(1-u)*(v0*(1-u)-v1*u)
	return ROOT[-1][1]

func foot(track:Array,t:float) -> Vector3:
	var p=track[0]
	for i in range(1,track.size()):
		var k=track[i]
		if t<=k[0]: break
		if t<k[1]:
			var u:float=(t-k[0])/(k[1]-k[0])
			var s:=smoothstep(0.,1.,u)
			return Vector3(lerpf(p[2],k[2],s),-k[3]*pow(sin(PI*u),1.6),lerpf(p[4],k[4],s))
		p=k
	return Vector3(p[2],0,p[4])

func poly(c:Color,xy:Array):
	var pts:=PackedVector2Array()
	for i in range(0,xy.size(),2):
		pts.append(Vector2(xy[i],xy[i+1]))
	draw_colored_polygon(pts,c)

func axis(a:Vector2,b:Vector2,width:float=1.):
	var d:=b-a
	draw_set_transform_matrix(Transform2D(Vector2(d.y,-d.x).normalized()*width,d,a))

# Bend a two-bone chain towards a chosen side of the target.
func joint(a:Vector2,b:Vector2,length:float,side:float) -> Vector2:
	var d:=b-a
	return (a+b)*.5 + Vector2(d.y,-d.x).normalized()*side*sqrt(maxf(0,length*length-d.length_squared()*.25))

func leg(hip:Vector2,step:Vector3,near:bool):
	var ankle:=Vector2(step.x,GROUND+step.y-15)
	var knee:=joint(hip,ankle,110.,step.z)
	var base:=INK if near else BLACK
	var edge:=CLOTH if near else INK
	axis(knee,ankle)
	poly(base,[-24,-.08,17,-.07,22,.28,16,.24,10,.65,6,.57,7,1.06,-10,1.07,-12,.68,-19,.43,-21,.61,-23,.33])
	poly(edge,[-14,.07,16,.01,8,.31,10,.23,3,.62,-3,.48,-2,.55,-10,.37])
	axis(hip,knee)
	poly(base,[-32,-.18,33,-.14,29,.37,32,.32,21,1.13,11,1.06,7,1.23,-4,1.05,-10,1.2,-13,1.03,-24,1.14,-23,.51,-28,.59])
	poly(edge,[-24,.06,26,.12,8,.53,11,.39,-10,.82,-7,.61,-21,.94,-18,.49])
	# Project heel and toe separately while the lifted foot turns towards us.
	var toe:=step.z*30.
	var l:=minf(toe,0.)
	var r:=maxf(toe,0.)
	draw_set_transform(ankle,step.z*minf(.78,-step.y*.011))
	poly(base,[-10,-10,9,-9,13+r*.4,2,15+r,9,14+r,14,2+r,15,-13+l,14,-14+l,9,-11+l*.4,3])
	if near:
		poly(SHADE,[-6,-7,7,-9,9+r*.3,1,12+r,9,7+r,11,3+r,9,2+r,13,-9+l,10,-6+l*.3,3])

func arm(shoulder:Vector2,wrist:Vector2,near:bool,side:float,swing:float):
	var elbow:=joint(shoulder,wrist,103.,-side*.78)
	var skin:=SKIN if near else SHADE
	axis(shoulder,elbow)
	poly(INK,[-20,-.05,21,-.11,11,.72,9,1.07,-10,1.04,-12,.7,-19,.41])
	poly(SHADE if near else INK,[-10,.28,9,.41,4,.85,7,.79,1,1.01,-9,.92])
	poly(SHIRT if near else CLOTH,[-22,-.03,-10,-.14,12,-.12,25,.14,20,.37,22,.59,12,.45,11,.64,0,.52,-8,.74,-10,.44,-22,.56,-19,.27])
	poly(INK,[-20,.1,-3,.45,-9,.33,-6,.55,-15,.42])
	axis(elbow,wrist)
	poly(INK,[-10,-.04,9,-.03,11,.24,6,1.1,-7,1.06,-8,.61,-12,.22])
	poly(skin,[-7,-.02,5,.04,6,.27,2,.18,3,1,-5,1,-4,.56,-9,.18])
	if near:
		poly(BAND,[-10,.91,9,.91,10,.99,-10,1.])
		poly(CLOTH,[-6,.93,-2,.93,-2,.98,-6,.98])
	draw_set_transform(wrist,swing,Vector2(1 if near else -1,1))
	poly(SHADE if near else INK,[-6,0,6,0,16,27,24,37,23,48,18,41,9,36,-13,37,-16,29])
	poly(skin,[-6,0,4,1,9,20,4,15,8,32,-3,28,-12,34,-13,23])
	for j in 4:
		var x:float=-13+j*7
		var y:float=[60,72,70,61][j]
		var tip:float=x+(j-1.5)*5
		poly(INK,[x-3,29,x+4,29,tip+3,y-12,tip+6,y-2,tip+2,y,tip-3,y-10])
		poly(skin,[x-3,29,x+1,30,tip,y-10,tip-3,y-13])

func torso(s:Vector2,h:Vector2,yaw:float):
	axis(s,h)
	var w:=yaw*13
	poly(INK,[-28,-.15,4,-.21,31,-.08,43,.19,35,.54,28,.69,37,1.21,24,1.12,21,1.35,6,1.24,-16,1.4,-17,1.19,-42,1.31,-33,.75,-49,.42,-42,.46,-46,.15])
	poly(SHIRT,[-29,-.12,0,-.2,27,-.07,34,.14,16+w,.52,11+w,.37,3,.68,-12,.46,-8,.65,-37,.37,-45,.18])
	poly(CLOTH,[-39,.15,-22,.32,-35,.11,-15,.31,-13,.15,2,.45,4,.3,18,.56,-6,.79,-8,.67,-27,.79,-37,.57])
	poly(SHIRT,[-28,.53,-3,.68,7,.56,-2,.86,27,.65,9,1.02,2,1.29,-9,1.16,-28,1.46,-22,1.17,-43,1.34,-29,.94,-34,.99])
	poly(INK,[-19,.79,4,.61,-16,.88,9,.77,-11,.93,-18,1.15,-16,.94,-27,1.12])
	poly(CLOTH,[-38,.2,-17,.01,-27,.17,0,.32,-17,.24,-13,.39])
	poly(Color("646974"),[w-6,.14,w+9,.18,w+8,.27,w-8,.23])
	poly(INK,[w+3,.18,w+6,.2,w+4,.23,w+2,.21])

func head(s:Vector2,yaw:float,pitch:float):
	var pos:=s+Vector2(59*yaw,9+pitch*33-32*(1.-yaw*yaw))
	axis(s,pos)
	poly(INK,[-16,-.2,21,-.24,13,.91,-15,1.03,-10,.72,-19,.35])
	var sign_x:=1. if yaw>0 else -1.
	var turn:=absf(yaw)
	if turn<.38:
		draw_set_transform(pos,.24*yaw)
		poly(INK,[-21,7,-24,-16,-16,-23,-21,-29,-4,-25,2,-31,6,-26,20,-28,16,-22,24,-18,20,9,10,22,-11,21])
		poly(SHADE,[-16,-15,14,-19,18,-11,8,-9,-13,-6,-9,-10])
		poly(SKIN,[-18,-4,-7,2,-1,-6,4,5,13,0,6,13,3,9,-6,9,-12,6])
		poly(SHADE,[-10,12,7,13,4,19,-6,19])
		return
	draw_set_transform(pos,sign_x*pitch,Vector2(sign_x,1))
	poly(INK,[-23,-10,-15,-24,-2,-28,15,-25,22,-17,21,-5,29,5,23,6,21,21,10,22,-1,16,-16,14,-25,6])
	poly(SHADE,[-8,-18,18,-20,21,-7,15,-3,24,6,20,20,8,19,-7,7])
	poly(SKIN,[8,-22,19,-18,21,-9,13,-8,10,-1,20,-4,25,4,21,6,22,10,14,10,20,14,20,19,9,15,2,6,5,-3,-2,-14])
	poly(BLACK,[-18,-14,8,-14,6,-8,21,-7,13,-4,8,2,6,-2,-1,2,-5,10,-18,7])
	poly(INK,[-27,5,-23,-8,-31,-16,-17,-13,-28,-23,-16,-20,-22,-29,-11,-24,-1,-33,-4,-27,12,-29,6,-26,23,-24,11,-22,20,-17,2,-18,-7,-9,-14,5,-21,12,-21,1])
	poly(SKIN,[-12,4,-16,-4,-10,-8,-5,-5,-5,0,-10,6])
	poly(INK,[-12,2,-14,-4,-10,-6,-7,-3,-11,-3,-9,1,-10,4])

func animate_subject(t:float):
	var a:=foot(NEAR,t)
	var b:=foot(FAR,t)
	var walk:=smoothstep(.85,1.45,t)*(1.-smoothstep(3.8,4.3,t))
	var step:=(t-1.04)*PI/.77
	var run:=smoothstep(5.06,5.46,t)*(1.-smoothstep(6.4,6.92,t))
	var stride:=(t-5.35)*PI/.29
	var look:=smoothstep(4.17,4.46,t)
	var chest:=smoothstep(4.36,5.09,t)
	var alert:=look*(1.-smoothstep(4.81,5.18,t))
	var low:=smoothstep(4.81,5.18,t)*(1.-smoothstep(5.18,5.5,t))
	var stop:=smoothstep(6.38,6.79,t)*(1.-.52*smoothstep(6.8,7.78,t))
	subject_pose(root_x(t),a,b,walk,step,run,stride,look,chest,alert,low,stop,t)

func subject_pose(center:float,a:Vector3,b:Vector3,walk:float,step:float,run:float,stride:float,look:float,chest:float,alert:float,low:float,stop:float,t:float):
	var yaw:=2.*chest-1.
	var breath:=sin(t*4.4)
	var height:=197.+breath*2.-walk*(18.+9*cos(step*2)) - low*38. - run*(37.+13*cos(stride*2)) - stop*40.
	var hip:=Vector2(center,GROUND-height)
	# Lower the pelvis if a long planted stride would overstretch the knee.
	for ankle in [a,b]:
		var dx:float=ankle.x-hip.x
		hip.y=maxf(hip.y,GROUND+ankle.y-15.-sqrt(maxf(0.,219.*219.-dx*dx)))
	var lean:=66.+walk*16.+run*43.+low*16.+stop*29.-alert*26.
	var shoulder:=hip+Vector2(lean*yaw+walk*6*cos(step),-sqrt(maxf(1300.,132.*132.-lean*lean)) + 13.+breath*3.)
	var head_yaw:=look*2.-1.
	var pitch:=.24+.14*sin(t*3.)-.19*walk-.59*alert+.31*low+.41*stop
	var swing:=walk*sin(step-1.1)*96.+run*sin(stride+.7)*165.+13.*sin(t*2.6)
	var reach:=stop*48.
	var near_s:=shoulder+Vector2(swing*.10-10,3)
	var far_s:=shoulder+Vector2(10-swing*.10,-4)
	var near_w:=near_s+Vector2(swing-22.-alert*100.+reach,223.-absf(swing)*.68-alert*67.-stop*30.).limit_length(218.)
	var far_w:=far_s+Vector2(-swing+16.+alert*65.,215.-absf(swing)*.67-alert*37.).limit_length(214.)
	near_w.y=minf(near_w.y,GROUND-74.)
	far_w.y=minf(far_w.y,GROUND-74.)
	draw_set_transform(Vector2(hip.x,GROUND),0,Vector2(145,10))
	draw_circle(Vector2.ZERO,1,Color("0304099c"))
	for f in [a,b]:
		draw_set_transform(Vector2(f.x+10*f.z,GROUND),0,Vector2(42,6))
		draw_circle(Vector2.ZERO,1,Color(0,0,0,.86*clampf(1.+f.y*.025,0,1)))
	leg(hip+Vector2(9,0),b,false)
	arm(far_s,far_w,false,yaw,swing*.004)
	leg(hip-Vector2(9,0),a,true)
	torso(shoulder,hip,yaw)
	head(shoulder,head_yaw,pitch)
	arm(near_s,near_w,true,yaw,-swing*.004+.12*breath)
	draw_set_transform(Vector2.ZERO)

func glass(t:float):
	var dt:=t-BREAK
	var at:=Vector2(1498,GROUND)
	if dt<0:
		if dt < -1.23: return
		draw_set_transform(at+Vector2(985.*dt,1176.*dt+830.*dt*dt-20.),dt*10.)
		draw_texture_rect_region(FLASK,Rect2(-30,-42,60,64),Rect2(0,0,600,638))
	else:
		for i in 21:
			var vy:=94.+absf(sin(i*4.2))*270.
			var age:=minf(dt,vy/740.)
			var p:=at+Vector2(cos(i*4.)*age*248.,age*(740.*age-vy)-i%5)
			draw_set_transform(p,i+age*9.)
			poly(BAND if i%3 else SKIN,[-5,1,5+i%5,-2,1,2])
	draw_set_transform(Vector2.ZERO)

func _draw():
	draw_texture_rect(ROOM,Rect2(0,0,1860,846),false)
	animate_subject(clock)
	glass(clock)
