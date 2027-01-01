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
# nom, rayon, dégâts, nombre de projectiles, rebond, couleur
var armes = [
	["Bombe Graffiti", 80.0, 55, 1, false, Color("ff2fa0")],
	["Ballon Piégé", 60.0, 45, 1, true, Color.WHITE],
	["Lance-Briques", 34.0, 22, 3, false, Color("b5482f")],
]
var arme = 0
var restants = 0
var meche = 0.0
var lancer = Vector2.ZERO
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
	var choix = bouton(ui, armes[0][0], 960)
	choix.position.y = 10
	choix.size = Vector2(300, 70)
	choix.button_down.connect(changer_arme.bind(choix))
	vent = randf_range(-80, 80)

func changer_arme(b):
	if not tir and not fini:
		arme = (arme + 1) % armes.size()
		b.text = armes[arme][0]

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
	lancer = visee * 4.2
	restants = armes[arme][3]
	projectile()

func projectile():
	restants -= 1
	meche = 2.5
	pos_obus = joueurs[actif].position + Vector2(0, -50)
	vit_obus = lancer

func fin_obus():
	if restants > 0:
		projectile()
	else:
		suivant()

func exploser():
	var r = armes[arme][1]
	terrain.creuser(pos_obus, r)
	for j in joueurs:
		var d = pos_obus.distance_to(j.position + Vector2(0, -24))
		if d < r + 35:
			j.blesser(int(armes[arme][2] * (1 - d / (r + 55))))
	fin_obus()

func voler(dt):
	vit_obus += Vector2(vent, 700) * dt
	var p = pos_obus + vit_obus * dt
	if p.x < 0 or p.x > 1280 or p.y > 690:
		fin_obus()
		return true
	if armes[arme][4]:
		meche -= dt
		if terrain.plein(p.x, p.y):
			var cx = terrain.plein(p.x, pos_obus.y)
			var cy = terrain.plein(pos_obus.x, p.y)
			if cx or not cy:
				vit_obus.x *= -1
			if cy or not cx:
				vit_obus.y *= -1
			vit_obus *= 0.65
		else:
			pos_obus = p
		if meche <= 0:
			exploser()
			return true
		return false
	pos_obus = p
	var touche = terrain.plein(p.x, p.y)
	for k in joueurs.size():
		if k != actif and p.distance_to(joueurs[k].position + Vector2(0, -24)) < 20:
			touche = true
	if touche:
		exploser()
	return touche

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
		for i in 4:
			if voler(delta / 4):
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
		draw_circle(pos_obus, 9, armes[arme][5])
	elif depart != null:
		var p = joueurs[actif].position + Vector2(0, -50)
		var v = visee * 4.2
		for i in range(1, 9):
			var t = i * 0.05
			draw_circle(p + v * t + Vector2(vent, 700) * t * t / 2, 4, Color("ffd23f"))
