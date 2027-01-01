extends Node2D
var nom = ""
var couleur = Color.WHITE
var pv = 100
var vy = 0.0
var terrain

func au_sol():
	return position.y >= terrain.hauteur(position.x) - 1

func marcher(sens, delta):
	var x = clamp(position.x + sens * 110 * delta, 10.0, 1270.0)
	if terrain.hauteur(x) > position.y - 14:
		position.x = x

func sauter():
	if au_sol():
		vy = -360.0
		position.y -= 2

func _process(delta):
	vy += 900 * delta
	position.y += vy * delta
	var h = terrain.hauteur(position.x)
	if position.y >= h:
		position.y = h
		vy = 0.0
	if position.y > 700:
		pv = 0
	queue_redraw()

func _draw():
	draw_rect(Rect2(-12, -36, 24, 30), couleur)
	draw_circle(Vector2(0, -46), 11, Color("c68a62"))
	draw_rect(Rect2(-14, -6, 12, 6), Color.WHITE)
	draw_rect(Rect2(2, -6, 12, 6), Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(-40, -66), "%s %d" % [nom, pv], HORIZONTAL_ALIGNMENT_CENTER, 80, 18)
