extends Node2D
## Gère les tours, la visée, le tir et l'interface.
const Terrain = preload("res://scripts/terrain.gd")
const Joueur = preload("res://scripts/player.gd")

var terrain
var joueurs = []
var actif = 0
var temps = 30.0
var vent = 0.0
var tir = false
var pos_obus = Vector2.ZERO
var vit_obus = Vector2.ZERO
var depart = null
var visee = Vector2.ZERO
var fini = false
var infos
var gauche
var droite

func _ready():
	RenderingServer.set_default_clear_color(Color("7db7e8"))
	var cam = Camera2D.new()
	cam.position = Vector2(640, 425)
	add_child(cam)
	terrain = Terrain.new()
	add_child(terrain)
	for d in [["Technicien", Color("222222"), 180], ["Nerveux", Color("bbbbbb"), 1100]]:
		var j = Joueur.new()
		j.nom = d[0]
		j.couleur = d[1]
		j.terrain = terrain
		j.position = Vector2(d[2], 200)
		add_child(j)
		joueurs.append(j)
	var ui = CanvasLayer.new()
	add_child(ui)
	infos = Label.new()
	infos.position = Vector2(20, 12)
	infos.add_theme_font_size_override("font_size", 30)
	ui.add_child(infos)
	gauche = bouton(ui, "<", 20)
	droite = bouton(ui, ">", 150)
	bouton(ui, "SAUT", 1140).button_down.connect(func(): if not tir and not fini: joueurs[actif].sauter())
	vent = randf_range(-80, 80)

func bouton(ui, texte, x):
	var b = Button.new()
	b.text = texte
	b.position = Vector2(x, 470)
	b.size = Vector2(120, 100)
	b.add_theme_font_size_override("font_size", 34)
	ui.add_child(b)
	return b

func _unhandled_input(e):
	if fini:
		if e is InputEventMouseButton and e.pressed:
			get_tree().reload_current_scene()
		return
	if tir:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			depart = e.position
			visee = Vector2.ZERO
		elif depart != null:
			if visee.length() > 30:
				tirer()
			depart = null
	elif e is InputEventMouseMotion and depart != null:
		visee = (depart - e.position).limit_length(220)

func tirer():
	tir = true
	pos_obus = joueurs[actif].position + Vector2(0, -50)
	vit_obus = visee * 4.2

func exploser():
	terrain.creuser(pos_obus, 55.0)
	for j in joueurs:
		var d = pos_obus.distance_to(j.position + Vector2(0, -24))
		if d < 90:
			j.blesser(int(50 * (1 - d / 110)))
	suivant()

func suivant():
	tir = false
	depart = null
	actif = 1 - actif
	temps = 30.0
	vent = randf_range(-80, 80)

func _process(delta):
	if fini:
		return
	if tir:
		vit_obus += Vector2(vent, 700) * delta
		for i in 4:
			pos_obus += vit_obus * delta / 4
			var touche = false
			for k in joueurs.size():
				if k != actif and pos_obus.distance_to(joueurs[k].position + Vector2(0, -24)) < 20:
					touche = true
			if pos_obus.x < 0 or pos_obus.x > 1280 or pos_obus.y > 690:
				suivant()
				break
			if touche or terrain.plein(pos_obus.x, pos_obus.y):
				exploser()
				break
	else:
		temps -= delta
		if gauche.is_pressed():
			joueurs[actif].marcher(-1, delta)
		if droite.is_pressed():
			joueurs[actif].marcher(1, delta)
		if temps <= 0:
			suivant()
	infos.text = "Tour : %s   Temps : %d   Vent : %d" % [joueurs[actif].nom, ceil(temps), int(vent)]
	var a = joueurs[0].pv
	var b = joueurs[1].pv
	if a <= 0 or b <= 0:
		fini = true
		var res = "Égalité" if a <= 0 and b <= 0 else "Victoire : " + joueurs[0 if a > 0 else 1].nom
		infos.text = res + " (touche l'écran pour rejouer)"
	queue_redraw()

func _draw():
	if tir:
		draw_circle(pos_obus, 7, Color("ff4d4d"))
	elif depart != null:
		var p = joueurs[actif].position + Vector2(0, -50)
		var v = visee * 4.2
		for i in range(1, 9):
			var t = i * 0.05
			draw_circle(p + v * t + Vector2(vent, 700) * t * t / 2, 4, Color("ffd23f"))
