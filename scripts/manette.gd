extends Control
## Joystick flottant : apparaît sous le doigt et le suit.
const RAYON = 85.0
var tenu = false
var centre = Vector2(190, 420)
var doigt = Vector2(190, 420)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func poser(p):
	tenu = true
	centre = p
	doigt = p

func bouger(p):
	doigt = p
	var d = doigt - centre
	if d.length() > RAYON:
		centre = doigt - d.normalized() * RAYON

func axe():
	return (doigt - centre).x / RAYON if tenu else 0.0

func axe_y():
	return (doigt - centre).y / RAYON if tenu else 0.0

func _draw():
	if not tenu:
		return
	var a = 0.45
	draw_circle(centre, RAYON, Color(1, 1, 1, a * 0.4))
	draw_arc(centre, RAYON, 0, TAU, 48, Color(1, 1, 1, a), 5)
	draw_circle(doigt, 38, Color(1, 1, 1, a))
