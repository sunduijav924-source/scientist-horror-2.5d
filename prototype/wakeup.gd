extends RefCounted
## Pose timing is local to the intro. Waiting for E never advances the sequence.
const SHEET = preload("res://wakeup.png")
const PHONE = preload("res://phone_right.png")
const FIRST := Rect2(663,79,579,153)
const REVEAL := 2.15
const FINISH := 4.16
# Time, source, bottom centre relative to standing feet, scale, texture.
# Keep the extended heel planted while the torso rises, then pull the feet in.
const POSES := [
	[0.0,  Rect2(15,85,605,137),   -26, .55, SHEET],
	[.16,  Rect2(55,320,587,242),  -20, .55, SHEET],
	[.56,  Rect2(685,253,501,301),   2, .55, SHEET],
	[1.08, Rect2(10,835,332,364),   -7, .55, SHEET],
	[1.42, Rect2(366,718,304,477),  23, .55, SHEET],
	# The near right sleeve crosses the chest. Align all three poses at the heel.
	[1.88, Rect2(218,4,368,865),    9, .37, PHONE],
	[2.08, Rect2(682,4,368,865),    9, .37, PHONE],
	[2.27, Rect2(1148,4,368,865),   9, .37, PHONE],
]
var light_time := 0.0
var rising := false
var time := 0.0
var phone_check := true  # №2 looks at the dead phone. №1's wake-up overrides this.

func finish() -> float:
	return FINISH

func ready_to_rise() -> bool:
	return light_time >= REVEAL and not rising

func advance(delta: float):
	light_time = minf(REVEAL,light_time+delta)
	if rising:
		time = minf(FINISH,time+delta)

func darkness() -> float:
	var t := light_time
	var flicker := .28*smoothstep(.36,.68,t)*(1.-smoothstep(.68,.93,t))
	flicker += .35*smoothstep(.94,1.23,t)*(1.-smoothstep(1.23,1.53,t))
	return 1.0 - flicker - smoothstep(1.29,REVEAL,t)

func pose() -> Array:
	if time >= 3.87:
		return POSES[6] if time < 4.0 else POSES[5]
	for i in range(POSES.size()-1,0,-1):
		if time >= POSES[i][0]:
			return POSES[i]
	return POSES[0]
