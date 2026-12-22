extends Node2D
## Caught: the lights die, two eyes wait in the dark, then the face is at the glass.
## Two creatures, two faces. One bright flash at most, no strobing.
const FACES := {
	"a": [preload("res://ward/scare/a_still.png"),preload("res://ward/scare/a_scream.png"),preload("res://ward/scare/a.wav")],
	"b": [preload("res://ward/scare/b_still.png"),preload("res://ward/scare/b_scream.png"),preload("res://ward/scare/b.wav")]}
const HAND := preload("res://ward/scare/hand.png")
const SCREEN := Rect2(0,0,1860,846)
## The wait is what frightens. After the first time it changes, so it can't be counted.
const WAITS := [.62,.20,.45,.08,.33]
const SLAM := .11
const HOLD := .85
const FADE := .30
var kind := ""
var time := 0.
var wait := .62
var count := 0
var screamed := false
var voice := AudioStreamPlayer.new()

func _ready():
	voice.volume_db = -3.
	add_child(voice)
	hide()

func start(is_crawler: bool):
	kind = "b" if is_crawler else "a"
	wait = WAITS[count%WAITS.size()]
	count += 1
	time = 0.
	screamed = false
	show()
	queue_redraw()

func stop():
	kind = ""
	voice.stop()
	hide()

## The scream may still be ringing when the game closes.
func _exit_tree():
	voice.stop()
	voice.stream = null

func active() -> bool:
	return kind != ""

func length() -> float:
	return wait+SLAM+HOLD+FADE

func advance(delta: float):
	time += delta
	if time >= wait and not screamed:
		screamed = true
		voice.stream = FACES[kind][2]
		voice.play()
	if time >= length():
		kind = ""  # The voice rings out over the dark.
		hide()
	queue_redraw()

func put(texture: Texture2D, at: Vector2, scale_now: Vector2, turn: float, tint: Color, pivot := Vector2(.5,.46)):
	draw_set_transform(at,turn,scale_now)
	draw_texture(texture,-texture.get_size()*pivot,tint)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if kind == "": return
	draw_rect(SCREEN,Color("020306"))
	var face: Array = FACES[kind]
	if time < wait:
		# Hardly there. It is already looking.
		var seen := smoothstep(wait*.25,wait,time)
		put(face[0],Vector2(930,410),Vector2.ONE*(.50+.03*seen),0.,Color(.34,.38,.52,seen*.75))
		return
	var t := time-wait
	var u := clampf(t/SLAM,0.,1.)
	var rush := 1.-pow(1.-u,3.)
	var hold := maxf(0.,t-SLAM)
	# Shake dies down while the face keeps pressing closer.
	var force := exp(-hold*3.2)*u
	var shake := Vector2(sin(t*91.)+.6*sin(t*57.+1.),cos(t*83.)+.5*sin(t*49.))*27.*force
	var size := lerpf(.52,1.16,rush)+hold*.16
	var tilt := (.05 if count%2 else -.07)*rush+.022*sin(t*70.)*force
	var gone := smoothstep(HOLD,HOLD+FADE*.6,hold)
	var tint := Color(1.32,1.27,1.25).lerp(Color(.95,.97,1.1),smoothstep(0.,.4,hold))
	tint.a = 1.-gone
	put(face[1],Vector2(930,lerpf(410.,440.,rush))+shake,Vector2(size,size*(1.+.05*sin(t*64.)*force)),tilt,tint,Vector2(.5,lerpf(.46,.635,rush)))
	# Hands close in from both sides, a moment behind the face.
	var reach := smoothstep(.02,.24,t)
	var dim := Color(.78,.8,.92,1.-gone)
	for side in [-1.,1.]:
		var from := Vector2(930+side*1500,980)
		var to := Vector2(930+side*(760-hold*60.),690)
		put(HAND,from.lerp(to,reach)-shake*.6,Vector2(-side*1.05,1.05),-side*(.62-.12*hold),dim,Vector2(.5,.5))
	if t < .07: draw_rect(SCREEN,Color(.80,.86,1.,.55*(1.-t/.07)))
