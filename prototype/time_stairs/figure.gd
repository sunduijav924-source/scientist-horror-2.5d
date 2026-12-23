extends RefCounted
## The joint poses and timing used to draw approach-v1, in local ankle coordinates.
var canvas: Node2D
var base: Transform2D
var matrix := Transform2D.IDENTITY
var light: float
var shadow: bool

func xf(v:Vector2,r:=0.,sc:=Vector2.ONE):
	matrix=Transform2D(r,sc,0.,v)

func xm(m:Transform2D):
	matrix=m

func shape(pts:PackedVector2Array,c:Color):
	if shadow and c.a < 1.: return
	var tint := Color("02030a") if shadow else Color(c.r*light,c.g*light,c.b*light,c.a)
	canvas.draw_colored_polygon(base * (matrix * pts),tint)

func circle(_v,r,c):
	var pts=PackedVector2Array()
	for i in 24: pts.append(Vector2.from_angle(i*TAU/24)*r)
	shape(pts,c)

var center:=0.
var heading:=-1.
var cycle:=0.
var step_length:=100.
var change:=0.
var strain:=0.
var reach_out:=0.

func paint(target:Node2D,t:float,at:Vector2,size:float,brightness:float,cast:bool):
	canvas=target
	light=brightness*(1.+.04*cos(8*t))
	shadow=cast
	var projection := Transform2D(Vector2.RIGHT,Vector2(.91,-.14),Vector2.ZERO) if cast else Transform2D.IDENTITY
	base=Transform2D(0.,Vector2.ONE*size,0.,at)*projection*Transform2D(0.,Vector2(0,-GROUND))
	change=.09*smoothstep(5.7,7.6,t)+.17*smoothstep(8.2,9.6,t)+.14*smoothstep(10.3,10.7,t)+.12*smoothstep(12.1,12.34,t)+.24*smoothstep(12.9,13.74,t)+.24*smoothstep(14.24,15.26,t)
	strain=0.
	for j in [6.7,9.33,10.52,12.44,13.36,14.73,15.49,17.05]:
		var v:float=t-j
		if v>0.: strain+=sin(v*16.)*exp(-v*4.2)
	reach_out=smoothstep(17.12,18.7,t)
	heading=-1. if t<12 else 1.
	center=0.
	var d:=smoothstep(4.67,6.7,t)+smoothstep(8.4,10.1,t)+smoothstep(16.22,17.08,t)
	cycle=d*PI
	var w:=sin(fposmod(d,1.)*PI)
	var crouch:=smoothstep(9.6,11.3,t)*.25+.45*smoothstep(12.18,13.35,t)-.52*smoothstep(13.6,14.6,t)+.35*smoothstep(15.2,15.75,t)-.18*smoothstep(16.25,17.2,t)
	var turn:=.5+.5*heading
	var face:=turn if t<10. else (.44*smoothstep(10.2,11.38,t) if t<12. else .6+.4*smoothstep(12.1,12.8,t))
	subject_pose(center,ankle(cycle,w,0),ankle(cycle+PI,w,0),w,cycle,0.,cycle,face,turn,0.,crouch,0.,t)

const GROUND := 714.0
const INK := Color("090a10")
const BLACK := Color("06070c")
const SHIRT := Color("303441")
const CLOTH := Color("1b1e29")
const SKIN := Color("575660")
const SHADE := Color("292833")
const BAND := Color("a2b0c5")
func poly(c:Color,xy:Array):
	var pts:=PackedVector2Array()
	for i in range(0,xy.size(),2):
		pts.append(Vector2(xy[i],xy[i+1]))
	shape(pts,c)

func axis(a:Vector2,b:Vector2,width:float=1.):
	var d:=b-a
	xm(Transform2D(Vector2(d.y,-d.x).normalized()*width,d,a))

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
	xf(ankle,step.z*minf(.78,-step.y*.011))
	poly(base,[-10,-10,9,-9,13+r*.4,2,15+r,9,14+r,14,2+r,15,-13+l,14,-14+l,9,-11+l*.4,3])
	if near:
		poly(SHADE,[-6,-7,7,-9,9+r*.3,1,12+r,9,7+r,11,3+r,9,2+r,13,-9+l,10,-6+l*.3,3])

func arm(shoulder:Vector2,wrist:Vector2,near:bool,side:float,swing:float):
	var elbow:=joint(shoulder,wrist,71.+32.*change,-side*.78)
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
	xf(wrist,swing,Vector2(1 if near else -1,.58+.42*change))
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
	var pos:=s+Vector2((7.+52.*change)*yaw,-41.+change*50.+pitch*29.-18.*(1.-yaw*yaw))
	axis(s,pos)
	poly(INK,[-16,-.2,21,-.24,13,.91,-15,1.03,-10,.72,-19,.35])
	var sign_x:=1. if yaw>0 else -1.
	var turn:=absf(yaw)
	if turn<.38:
		xf(pos,.24*yaw)
		poly(INK,[-21,7,-24,-16,-16,-23,-21,-29,-4,-25,2,-31,6,-26,20,-28,16,-22,24,-18,20,9,10,22,-11,21])
		poly(SHADE,[-16,-15,14,-19,18,-11,8,-9,-13,-6,-9,-10])
		poly(SKIN,[-18,-4,-7,2,-1,-6,4,5,13,0,6,13,3,9,-6,9,-12,6])
		poly(SHADE,[-10,12,7,13,4,19,-6,19])
		return
	xf(pos,sign_x*pitch,Vector2(sign_x,1))
	poly(INK,[-23,-10,-15,-24,-2,-28,15,-25,22,-17,21,-5,29,5,23,6,21,21,10,22,-1,16,-16,14,-25,6])
	poly(SHADE,[-8,-18,18,-20,21,-7,15,-3,24,6,20,20,8,19,-7,7])
	poly(SKIN,[8,-22,19,-18,21,-9,13,-8,10,-1,20,-4,25,4,21,6,22,10,14,10,20,14,20,19,9,15,2,6,5,-3,-2,-14])
	poly(BLACK,[-18,-14,8,-14,6,-8,21,-7,13,-4,8,2,6,-2,-1,2,-5,10,-18,7])
	poly(INK,[-27,5,-23,-8,-31,-16,-17,-13,-28,-23,-16,-20,-22,-29,-11,-24,-1,-33,-4,-27,12,-29,6,-26,23,-24,11,-22,20,-17,2,-18,-7,-9,-14,5,-21,12,-21,1])
	poly(SKIN,[-12,4,-16,-4,-10,-8,-5,-5,-5,0,-10,6])
	poly(INK,[-12,2,-14,-4,-10,-6,-7,-3,-11,-3,-9,1,-10,4])

func subject_pose(center:float,a:Vector3,b:Vector3,walk:float,step:float,run:float,stride:float,look:float,chest:float,alert:float,low:float,stop:float,t:float):
	var yaw:=2.*chest-1.
	var breath:=sin(t*4.4)
	var height:=228.-31.*change+breath*2.-walk*(18.+9*cos(step*2)) - low*38. - run*(37.+13*cos(stride*2)) - stop*40.
	var hip:=Vector2(center,GROUND-height)
	# Lower the pelvis if a long planted stride would overstretch the knee.
	for ankle in [a,b]:
		var dx:float=ankle.x-hip.x
		hip.y=maxf(hip.y,GROUND+ankle.y-15.-sqrt(maxf(0.,219.*219.-dx*dx)))
	var lean:=6.+65.*change+strain*31.+walk*10.+run*43.+low*16.+stop*29.-alert*26.
	var shoulder:=hip+Vector2(lean*yaw+walk*6*cos(step),-sqrt(maxf(1300.,132.*132.-lean*lean)) + 13.+breath*3.)
	var head_yaw:=look*2.-1.
	var pitch:=.24+.14*sin(t*3.)-.19*walk-.59*alert+.31*low+.41*stop
	pitch+=strain*.98-.42*reach_out-.31*(1.-change)
	var swing:=walk*sin(step-1.1)*96.+run*sin(stride+.7)*165.+13.*sin(t*2.6)
	var reach:=stop*48.
	var near_s:=shoulder+Vector2(swing*.10-10,3)
	var far_s:=shoulder+Vector2(10-swing*.10,-4)
	var near_w:=near_s+Vector2(swing-22.-alert*100.+reach,223.-absf(swing)*.68-alert*67.-stop*30.).limit_length(218.)
	var far_w:=far_s+Vector2(-swing+16.+alert*65.,215.-absf(swing)*.67-alert*37.).limit_length(214.)
	var extension:=139.+change*76.
	near_w=near_s+Vector2(13.*yaw+swing*.48+strain*45.+reach_out*68.,extension-absf(swing)*.32-reach_out*171.+strain*36.).limit_length(extension)
	far_w=far_s+Vector2(-swing*.49+18.*yaw-strain*41.,extension-absf(swing)*.32+strain*38.).limit_length(extension)
	near_w.y=minf(near_w.y,GROUND-74.)
	far_w.y=minf(far_w.y,GROUND-74.)
	xf(Vector2(hip.x,GROUND),0,Vector2(145,10))
	circle(Vector2.ZERO,1,Color("0304099c"))
	for f in [a,b]:
		xf(Vector2(f.x+10*f.z,GROUND),0,Vector2(42,6))
		circle(Vector2.ZERO,1,Color(0,0,0,.86*clampf(1.+f.y*.025,0,1)))
	leg(hip+Vector2(9,0),b,false)
	arm(far_s,far_w,false,yaw,swing*.004)
	leg(hip-Vector2(9,0),a,true)
	torso(shoulder,hip,yaw)
	head(shoulder,head_yaw,pitch)
	arm(near_s,near_w,true,yaw,-swing*.004+.12*breath-reach_out*1.94+strain*.65)
	xf(Vector2.ZERO)

func ankle(angle:float, strength:float, run:float) -> Vector3:
	# Plant for half a cycle. Cancel the hip travel exactly during contact.
	var u := fposmod(angle,TAU)/PI
	var progress := smoothstep(0.,1.,u) if u < 1. else 2.-u
	var offset := lerpf(29.*cos(angle-cycle),(progress-.5)*step_length,strength)
	return Vector3(center+heading*offset,-maxf(0.,sin(angle))*(32.+run*50.)*strength,heading)

