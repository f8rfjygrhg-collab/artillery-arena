extends Node2D
var nom = ""
var couleur = Color.WHITE
var pv = 100
var vy = 0.0
var terrain
var perte = 0
var t_perte = 0.0

func blesser(n):
	pv = max(0, pv - n)
	perte = n
	t_perte = 1.5

func au_sol():
	return terrain.plein(position.x, position.y + 2)

func marcher(sens, delta):
	var x = clamp(position.x + sens * 110 * delta, 10.0, 1270.0)
	# on grimpe les petites marches
	for monte in 15:
		var y = position.y - monte
		if not terrain.plein(x, y) and not terrain.plein(x, y - 40):
			position = Vector2(x, y)
			return

func sauter():
	if au_sol():
		vy = -360.0
		position.y -= 2

func _process(delta):
	vy += 900 * delta
	var dy = vy * delta
	var n = max(1, ceili(abs(dy)))
	for i in n:
		var bloque = terrain.plein(position.x, position.y + 1) if dy > 0 else terrain.plein(position.x, position.y - 50)
		if bloque:
			vy = 0.0
			break
		position.y += dy / n
	if position.y > 700:
		pv = 0
	t_perte -= delta
	queue_redraw()

func _draw():
	draw_rect(Rect2(-12, -36, 24, 30), couleur)
	draw_circle(Vector2(0, -46), 11, Color("c68a62"))
	draw_rect(Rect2(-14, -6, 12, 6), Color.WHITE)
	draw_rect(Rect2(2, -6, 12, 6), Color.WHITE)
	var f = ThemeDB.fallback_font
	draw_string(f, Vector2(-50, -80), "%s %d" % [nom, pv], HORIZONTAL_ALIGNMENT_CENTER, 100, 18)
	draw_rect(Rect2(-32, -74, 64, 11), Color.BLACK)
	var c = Color("3ddc5a") if pv > 50 else (Color("ffb02e") if pv > 25 else Color("ff3b30"))
	draw_rect(Rect2(-30, -72, 60 * pv / 100.0, 7), c)
	if t_perte > 0:
		draw_string(f, Vector2(-40, -130 + t_perte * 20), "-%d" % perte, HORIZONTAL_ALIGNMENT_CENTER, 80, 32, Color("ff3b30"))
