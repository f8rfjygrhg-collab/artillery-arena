extends Node2D
const Dessin = preload("res://scripts/image_technicien.gd")
static var TECHNICIEN = null
var genre = 0   # 0 Technicien, 1 Boss, 2 Nerveux
var equipe = 0
var nom = ""
var pv = 100
var vy = 0.0
var vx = 0.0
var regard = 1
var couleur_basket = null
var t_marche = 0.0
var t_tir = 0.0
var allure = 0.0
var sauts = 0
var message = ""
var jet = 0.0
var pousse = Vector2.ZERO
var bouclier = false
var pouvoir_utilise = false
var leurre = false
var terrain
var perte = 0
var t_perte = 0.0

func blesser(n):
	if bouclier:
		n = int(n * 0.25)
	pv = max(0, pv - n)
	message = "-%d" % n
	t_perte = 1.5

func _ready():
	if TECHNICIEN == null:
		TECHNICIEN = Dessin.texture()

func corps():
	var h = 112 if genre == 0 else 92
	return Rect2(position + Vector2(-21, 4 - h), Vector2(42, h))

func distance(p):
	var c = corps()
	return p.distance_to(p.clamp(c.position, c.end))

func annoncer(texte):
	message = texte
	t_perte = 1.5

func au_sol():
	return terrain.plein(position.x, position.y + 2)

func marcher(sens, delta):
	regard = sens
	t_marche = 0.15
	allure = min(190.0, max(allure, 80.0) + 500 * delta)
	var x = clamp(position.x + sens * allure * delta, 10.0, 1270.0)
	for monte in 27:
		var y = position.y - monte
		if not terrain.plein(x, y) and not terrain.plein(x, y - 40):
			position = Vector2(x, y)
			return

func sauter():
	if au_sol():
		sauts = 0
	if sauts < 2:
		sauts += 1
		vy = -420.0
		vx = 170.0 * regard
		position.y -= 3

func propulser():
	vy = -620.0
	vx = 200.0 * regard
	position.y -= 4

func _process(delta):
	if pv <= 0:
		visible = false
		return
	if jet > 0:   # jetpack : le joystick dirige, la gravité est coupée
		jet -= delta
		var nx = clamp(position.x + pousse.x * 230 * delta, 10.0, 1270.0)
		if not terrain.plein(nx, position.y - 10):
			position.x = nx
		var ny = max(160.0, position.y + (pousse.y * 230 + 25) * delta)
		if not terrain.plein(position.x, ny) and not terrain.plein(position.x, ny - 50):
			position.y = ny
		vy = 0.0
		vx = 0.0
	var x = clamp(position.x + vx * delta, 10.0, 1270.0)
	if not terrain.plein(x, position.y - 10):
		position.x = x
	if jet <= 0:
		vy += 900 * delta
	var dy = vy * delta
	var n = max(1, ceili(abs(dy)))
	for i in n:
		var bloque = terrain.plein(position.x, position.y + 1) if dy > 0 else terrain.plein(position.x, position.y - 50)
		if bloque:
			if dy > 0:
				vx = 0.0
			vy = 0.0
			break
		position.y += dy / n
	if position.y > 700:
		pv = 0
	t_perte -= delta
	t_marche -= delta
	if t_marche <= 0:
		allure = 0.0
	t_tir -= delta
	queue_redraw()

func boite(x, y, l, h, c):
	draw_rect(Rect2(x - 1.5, y - 1.5, l + 3, h + 3), Color("14141c"))
	draw_rect(Rect2(x, y, l, h), c)

func _draw():
	var haut = [Color("23232b"), Color("16161c"), Color("d9dbe0")][genre]
	var bas = [Color("23232b"), Color("c9ccd3"), Color("b9bdc6")][genre]
	var basket = [Color("2f6bff"), Color.WHITE, Color("e0323c")][genre]
	if genre == 0 and TECHNICIEN != null:   # vrai dessin : il se balance en marchant
		var rebond = abs(sin(Time.get_ticks_msec() * 0.015)) * 5.0 if t_marche > 0 else 0.0
		var l = 108.0 * TECHNICIEN.get_width() / TECHNICIEN.get_height()
		draw_set_transform(Vector2(0, -rebond), 0.06 * regard if t_marche > 0 else 0.0, Vector2(regard, 1))
		draw_circle(Vector2(0, rebond), 18, Color("3aa0ff") if equipe == 0 else Color("ffb02e"))
		draw_texture_rect(TECHNICIEN, Rect2(-l / 2, -105, l, 108), false)
		if t_tir > 0:
			boite(20 - t_tir * 12, -52, 12, 10, Color("555a66"))
		draw_set_transform(Vector2.ZERO)
		dessiner_infos(-126)
		return
	if couleur_basket != null:
		basket = couleur_basket
	var pas = sin(Time.get_ticks_msec() * 0.018) * 4.0 if t_marche > 0 else 0.0
	var peau = [Color("a86b45"), Color("8a5534"), Color("d39a72")][genre]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(regard * 1.35, 1.35))
	draw_circle(Vector2(0, 0), 15, Color("3aa0ff") if equipe == 0 else Color("ffb02e"))
	boite(-9 + pas, -18, 7, 13, bas)
	boite(2 - pas, -18, 7, 13, bas)
	for bx in [-12 + pas, 1 - pas]:
		boite(bx, -6, 12, 5, basket)
		draw_rect(Rect2(bx, -2, 13, 2), Color.WHITE)
	boite(-11, -36, 22, 19, haut)
	draw_line(Vector2(-10, -35), Vector2(9, -19), Color("6b4a2b"), 3)
	boite(-2, -23, 13, 8, Color("3a2a1c"))
	if t_tir > 0:
		var recul = t_tir * 12
		boite(4 - recul, -34, 18, 6, haut)
		boite(20 - recul, -38, 10, 10, Color("555a66"))
	draw_circle(Vector2(1, -48), 13, Color("14141c"))
	draw_circle(Vector2(1, -48), 11.5, peau)
	draw_circle(Vector2(7, -49), 2, Color("14141c"))
	if genre == 0:
		boite(-11, -62, 22, 8, Color("14141c"))
		boite(-19, -57, 9, 3, Color("14141c"))
	elif genre == 1:
		for i in 5:
			draw_circle(Vector2(-9 + i * 5, -59), 5, Color("1c130d"))
		boite(0, -52, 14, 5, Color("0a0a0a"))
	else:
		draw_arc(Vector2(0, -48), 14, 1.6, 5.4, 16, haut, 7)
		boite(-9, -62, 20, 7, Color("f2f2f2"))
		boite(9, -57, 9, 3, Color("f2f2f2"))
	draw_set_transform(Vector2.ZERO)
	dessiner_infos(-100)

func dessiner_infos(haut_nom):
	var haut = haut_nom
	if jet > 0:
		draw_circle(Vector2(-14 * regard, 4), 8 + randf() * 5, Color("ff9a1f"))
		draw_rect(Rect2(-22 * regard - 5, -46, 10, 26), Color("8a8f9c"))
	if bouclier:
		draw_arc(Vector2(0, -40), 50, 0, TAU, 32, Color("4fc3ff"), 4)
	var f = ThemeDB.fallback_font
	draw_string(f, Vector2(-70, haut), "%s %d" % [nom, pv], HORIZONTAL_ALIGNMENT_CENTER, 140, 16)
	draw_rect(Rect2(-32, haut + 5, 64, 9), Color.BLACK)
	var c = Color("3ddc5a") if pv > 50 else (Color("ffb02e") if pv > 25 else Color("ff3b30"))
	draw_rect(Rect2(-30, haut + 7, 60 * pv / 100.0, 5), c)
	if t_perte > 0:
		draw_string(f, Vector2(-40, -130 + t_perte * 20), message, HORIZONTAL_ALIGNMENT_CENTER, 80, 28, Color("ff3b30") if message.begins_with("-") else Color("1f9d45"))
