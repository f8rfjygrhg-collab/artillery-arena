extends Node2D
## Gère les tours, la visée, le tir et l'interface.
const Terrain = preload("res://scripts/terrain.gd")
const Joueur = preload("res://scripts/player.gd")

var terrain
var joueurs = []
var leurres = []
var equipe = 0
var rang = [0, 0]
var bouton_pouvoir
const Effets = preload("res://scripts/effets.gd")
var effets
var cam
var zoom_actif = true
var caisses = []
var tours = 0
var xp = 0
static var reglages = {"carte": 0, "ia": 1, "bleu": 0, "orange": 1, "solo": false}
static var rejouer = false
const COULEURS = [Color("2f6bff"), Color("e0323c"), Color.WHITE, Color("222222"), Color("39d353"), Color("ffd23f")]
const NOMS_COULEURS = ["bleu", "rouge", "blanc", "noir", "vert", "jaune"]
var attente = true
var solo = false
var reflexion = 1.5
const NOMS = ["Technicien", "Boss", "Nerveux"]
const POUVOIRS = ["LEURRE", "PROPULSEUR", "BOUCLIER"]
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
	# nom, rayon, dégâts, nombre, rebond, couleur, gravité, vent, creuse
	["Bombe Graffiti", 80.0, 55, 1, false, Color("ff2fa0"), 1.0, 1.0, true],
	["Ballon Piégé", 60.0, 45, 1, true, Color.WHITE, 1.0, 1.0, true],
	["Lance-Briques", 34.0, 22, 3, false, Color("b5482f"), 1.0, 1.0, true],
	["Drone Explosif", 55.0, 40, 1, false, Color("34e0d0"), 0.3, 0.0, true],
	["Caisson", 120.0, 20, 1, false, Color("9b6bff"), 1.0, 1.0, false],
	["Fumigène", 90.0, 0, 1, true, Color("aaaaaa"), 1.0, 1.0, false],
]
var arme = 0
var restants = 0
var meche = 0.0
var lancer = Vector2.ZERO
var gauche
var choix
var droite

func _ready():
	RenderingServer.set_default_clear_color(Color("7db7e8"))
	cam = Camera2D.new()
	cam.position = Vector2(640, 425)
	add_child(cam)
	terrain = Terrain.new()
	add_child(terrain)
	for i in 6:
		var x = [80, 260, 400, 880, 1020, 1200][i]
		joueurs.append(creer(i % 3, int(i / 3), Vector2(x, 200)))
	effets = Effets.new()
	add_child(effets)
	var ui = CanvasLayer.new()
	add_child(ui)
	infos = Label.new()
	infos.position = Vector2(20, 12)
	infos.add_theme_font_size_override("font_size", 30)
	ui.add_child(infos)
	gauche = bouton(ui, "<", 20)
	droite = bouton(ui, ">", 150)
	bouton(ui, "SAUT", 1140).button_down.connect(sauter)
	bouton_pouvoir = bouton(ui, "", 870)
	bouton_pouvoir.size.x = 250
	bouton_pouvoir.button_down.connect(pouvoir)
	choix = bouton(ui, armes[0][0], 960)
	choix.position.y = 10
	choix.size = Vector2(300, 70)
	choix.button_down.connect(changer_arme.bind(choix))
	vent = randf_range(-80, 80)
	gros(ui, "ZOOM", 720, 10, 110).pressed.connect(func(): zoom_actif = not zoom_actif)
	gros(ui, "SON", 840, 10, 110).pressed.connect(couper)
	var sauvegarde = ConfigFile.new()
	if sauvegarde.load("user://save.cfg") == OK:
		xp = sauvegarde.get_value("joueur", "xp", 0)
	menu()

func couper():
	if effets.musique:
		effets.musique.stream_paused = not effets.musique.stream_paused

func gagner(points):
	xp += points
	var sauvegarde = ConfigFile.new()
	sauvegarde.set_value("joueur", "xp", xp)
	sauvegarde.save("user://save.cfg")

func camera(delta):
	var z = 1.4 if zoom_actif and depart == null and not attente and not fini else 1.0
	cam.zoom = cam.zoom.lerp(Vector2(z, z), min(1.0, delta * 4))
	var cible = Vector2(640, 425)
	if z > 1.0:
		cible = pos_obus if tir else joueurs[actif].position
	var demi = Vector2(640, 295) / cam.zoom.x
	cible.x = clamp(cible.x, demi.x, 1280 - demi.x)
	cible.y = clamp(cible.y, 130 + demi.y, max(130 + demi.y, 720 - demi.y))
	cam.position = cam.position.lerp(cible, min(1.0, delta * 5))

func maj_caisses(delta):
	for i in range(caisses.size() - 1, -1, -1):
		var c = caisses[i]
		if not terrain.plein(c.x, c.y + 10):
			c.y += 120 * delta
		caisses[i] = c
		var prise = c.y > 700
		for j in joueurs:
			if not prise and j.pv > 0 and j.position.distance_to(c) < 34:
				j.pv = min(100, j.pv + 30)
				effets.son(990.0, 0.3, 0.0)
				prise = true
		if prise:
			caisses.remove_at(i)

func ecran():
	var couche = CanvasLayer.new()
	couche.layer = 2
	add_child(couche)
	var fond = ColorRect.new()
	fond.color = Color(0.08, 0.13, 0.24, 0.92)
	fond.size = Vector2(1280, 590)
	couche.add_child(fond)
	return couche

func gros(parent, texte, x, y, largeur):
	var b = bouton(parent, texte, x)
	b.position.y = y
	b.size.x = largeur
	return b

func titre(parent, texte):
	var t = Label.new()
	t.text = texte
	t.size.x = 1280
	t.position.y = 40
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 70)
	parent.add_child(t)

func menu():
	var couche = ecran()
	if rejouer:
		rejouer = false
		commencer.call_deferred(reglages.solo, couche)
		return
	var fond = couche.get_child(0)
	titre(fond, "ARTILLERY ARENA")
	titre(fond, "XP : %d   (noir 100, vert 300, jaune 600)" % xp)
	var t = fond.get_child(fond.get_child_count() - 1)
	t.position.y = 125
	t.add_theme_font_size_override("font_size", 26)
	var nb = 3 + int(xp >= 100) + int(xp >= 300) + int(xp >= 600)
	var x = 30
	for c in [["carte", "Carte : ", ["Toits", "Vieux-Port", "City Stade"]], ["ia", "IA : ", ["facile", "moyen", "difficile"]], ["bleu", "Bleus : ", NOMS_COULEURS.slice(0, nb)], ["orange", "Orange : ", NOMS_COULEURS.slice(0, nb)]]:
		var b = gros(fond, c[1] + c[2][reglages[c[0]]], x, 200, 295)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(cycler.bind(b, c[0], c[1], c[2]))
		x += 308
	gros(fond, "2 JOUEURS", 210, 390, 400).pressed.connect(commencer.bind(false, couche))
	gros(fond, "SOLO contre l'IA", 670, 390, 400).pressed.connect(commencer.bind(true, couche))

func cycler(b, cle, prefixe, noms):
	reglages[cle] = (reglages[cle] + 1) % noms.size()
	b.text = prefixe + noms[reglages[cle]]

func commencer(mode, couche):
	solo = mode
	reglages.solo = mode
	terrain.generer(reglages.carte)
	for j in joueurs:
		j.position.y = 200
		j.couleur_basket = COULEURS[reglages.bleu if j.equipe == 0 else reglages.orange]
	attente = false
	couche.queue_free()
	effets.jouer_musique()
	effets.son(660.0, 0.2, 0.0)

func fin(texte):
	var points = 50
	if solo:
		points = 100 if vivants(0) > 0 else 30
	gagner(points)
	texte += "  +%d XP" % points
	var couche = ecran()
	var fond = couche.get_child(0)
	titre(fond, texte)
	gros(fond, "REJOUER", 210, 300, 400).pressed.connect(recharger.bind(true))
	gros(fond, "MENU", 670, 300, 400).pressed.connect(recharger.bind(false))
	effets.son(520.0, 0.8, 0.0)

func recharger(direct):
	rejouer = direct
	get_tree().reload_current_scene()

func humain():
	return not attente and not (solo and equipe == 1)

func ia():
	var moi = joueurs[actif]
	var meilleur = Vector2(-300, -600)
	var score = INF
	arme = 0 if randf() < 0.7 else 2
	for essai in [25, 90, 250][reglages.ia]:
		var v = Vector2.from_angle(randf_range(-PI, 0)) * randf_range(250, 920)
		var p = moi.position + Vector2(0, -60)
		var w = v
		for t in 200:
			w += Vector2(vent, 700) * 0.02
			p += w * 0.02
			if p.y > 690 or p.x < 0 or p.x > 1280 or (t > 4 and terrain.plein(p.x, p.y)):
				break
		for j in joueurs:
			if j.equipe == 0 and j.pv > 0:
				var d = p.distance_to(j.position)
				if p.distance_to(moi.position) < 130:
					d += 1000
				if effets.dans_fumee(j.position):
					d += randf() * 150
				if d < score:
					score = d
					meilleur = v
	visee = meilleur.rotated(randf_range(-1, 1) * [0.16, 0.07, 0.02][reglages.ia]) / 4.2
	tirer()

func creer(genre, camp, pos):
	var j = Joueur.new()
	j.genre = genre
	j.equipe = camp
	j.nom = NOMS[genre]
	j.regard = 1 if camp == 0 else -1
	j.terrain = terrain
	j.position = pos
	add_child(j)
	return j

func sauter():
	if humain() and not tir and not fini:
		joueurs[actif].sauter()
		effets.son(420.0, 0.12, 0.0)

func pouvoir():
	var j = joueurs[actif]
	if not humain() or tir or fini or j.pouvoir_utilise:
		return
	j.pouvoir_utilise = true
	effets.son(880.0, 0.3, 0.0)
	if j.genre == 0:
		var faux = creer(0, j.equipe, j.position)
		faux.regard = j.regard
		faux.pv = j.pv
		faux.leurre = true
		leurres.append(faux)
	elif j.genre == 1:
		j.propulser()
	else:
		j.bouclier = true

func vivants(camp):
	return joueurs.filter(func(j): return j.equipe == camp and j.pv > 0).size()

func changer_arme(b):
	if humain() and not tir and not fini:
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
		return
	if tir or not humain():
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
	effets.son(300.0, 0.25, 0.15)
	joueurs[actif].t_tir = 0.4
	projectile()

func projectile():
	restants -= 1
	meche = 2.5
	pos_obus = joueurs[actif].position + Vector2(0, -60)
	vit_obus = lancer

func fin_obus():
	if restants > 0:
		projectile()
	else:
		suivant()

func exploser():
	var r = armes[arme][1]
	if armes[arme][8]:
		terrain.creuser(pos_obus, r)
	if arme == 5:
		effets.fumee(pos_obus)
	else:
		effets.exploser(pos_obus, r, armes[arme][5])
	for f in leurres.duplicate():
		if pos_obus.distance_to(f.position + Vector2(0, -24)) < r + 35:
			leurres.erase(f)
			f.queue_free()
	for j in joueurs:
		var d = pos_obus.distance_to(j.position + Vector2(0, -24))
		if d < r + 35 and armes[arme][2] > 0:
			j.blesser(int(armes[arme][2] * (1 - d / (r + 55))))
			if not armes[arme][8]:
				j.vx = 260.0 if j.position.x > pos_obus.x else -260.0
				j.vy = -380.0
				j.position.y -= 4
	fin_obus()

func voler(dt):
	vit_obus += Vector2(vent * armes[arme][7], 700 * armes[arme][6]) * dt
	if arme == 3:
		for j in joueurs:
			if j.equipe != equipe and j.pv > 0 and j.position.distance_to(pos_obus) < 220:
				vit_obus += (j.position + Vector2(0, -30) - pos_obus).normalized() * 900 * dt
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
	for j in joueurs + leurres:
		if j != joueurs[actif] and j.pv > 0 and p.distance_to(j.position + Vector2(0, -24)) < 28:
			touche = true
	if touche:
		exploser()
	return touche

func suivant():
	tir = false
	depart = null
	equipe = 1 - equipe
	for i in 3:
		rang[equipe] = (rang[equipe] + 1) % 3
		actif = equipe * 3 + rang[equipe]
		if joueurs[actif].pv > 0:
			break
	joueurs[actif].bouclier = false
	temps = 30.0
	reflexion = 1.5
	effets.tour()
	tours += 1
	if tours % 3 == 0:
		caisses.append(Vector2(randf_range(100, 1180), 150))
	vent = randf_range(-80, 80)

func _process(delta):
	camera(delta)
	if fini or attente:
		return
	maj_caisses(delta)
	if tir:
		for i in 4:
			if voler(delta / 4):
				break
	elif solo and equipe == 1:
		reflexion -= delta
		if reflexion <= 0:
			ia()
	else:
		temps -= delta
		if gauche.is_pressed():
			joueurs[actif].marcher(-1, delta)
		if droite.is_pressed():
			joueurs[actif].marcher(1, delta)
		if temps <= 0:
			suivant()
	var j = joueurs[actif]
	infos.text = "Équipe %s : %s   Temps : %d   Vent : %d" % ["BLEUE" if equipe == 0 else "ORANGE", j.nom, ceil(temps), int(vent)]
	bouton_pouvoir.text = POUVOIRS[j.genre]
	choix.text = armes[arme][0]
	bouton_pouvoir.disabled = j.pouvoir_utilise
	var a = vivants(0)
	var b = vivants(1)
	if a == 0 or b == 0:
		fini = true
		var res = "Égalité" if a == b else "Victoire équipe " + ("BLEUE" if a > 0 else "ORANGE")
		fin(res)
	elif j.pv <= 0 and not tir:
		suivant()
	queue_redraw()

func _draw():
	if reglages.carte == 1:
		draw_port()
	elif reglages.carte == 2:
		draw_stade()
	else:
		draw_ville()
	for c in caisses:
		draw_rect(Rect2(c.x - 12, c.y - 14, 24, 24), Color.WHITE)
		draw_rect(Rect2(c.x - 3, c.y - 11, 6, 18), Color("e0323c"))
		draw_rect(Rect2(c.x - 9, c.y - 5, 18, 6), Color("e0323c"))
	if tir:
		draw_circle(pos_obus, 9, armes[arme][5])
	elif depart != null:
		var p = joueurs[actif].position + Vector2(0, -60)
		var v = visee * 4.2
		for i in range(1, 9):
			var t = i * 0.05
			draw_circle(p + v * t + Vector2(vent * armes[arme][7], 700 * armes[arme][6]) * t * t / 2, 4, Color("ffd23f"))

func draw_ville():
	draw_circle(Vector2(1050, 220), 45, Color("ffe08a"))
	draw_circle(Vector2(640, 760), 400, Color("8f8fae"))
	draw_rect(Rect2(615, 290, 50, 90), Color("d8c7b0"))
	draw_rect(Rect2(630, 245, 20, 50), Color("d8c7b0"))
	draw_circle(Vector2(640, 238), 9, Color("f2c14e"))
	for i in 14:
		var x = i * 95 - 10
		var h = 180 + (i * 73) % 130
		draw_rect(Rect2(x, 720 - h, 75, h), Color("c9a98f") if i % 2 == 0 else Color("b99a8c"))
		for y in range(720 - h + 15, 690, 35):
			for k in 3:
				draw_rect(Rect2(x + 10 + k * 22, y, 10, 16), Color("5f6f92"))

func draw_port():
	draw_circle(Vector2(240, 220), 45, Color("ffe08a"))
	draw_circle(Vector2(900, 720), 300, Color("9d9a8c"))
	draw_rect(Rect2(875, 340, 50, 90), Color("d8c7b0"))
	draw_circle(Vector2(900, 332), 10, Color("f2c14e"))
	draw_rect(Rect2(0, 520, 1280, 200), Color("4d93c4"))
	for i in 16:
		var x = i * 82 + 20
		draw_line(Vector2(x, 560), Vector2(x, 450 + i % 3 * 20), Color("eeeeee"), 3)
		draw_rect(Rect2(x - 22, 556, 46, 12), Color("ffffff"))

func draw_stade():
	for i in 10:
		draw_rect(Rect2(i * 135, 360 + i % 3 * 30, 110, 320), Color("c3ab9c"))
	draw_rect(Rect2(0, 500, 1280, 190), Color("7c7f8c"))
	for i in 12:
		draw_circle(Vector2(i * 115 + 50, 610 + i % 2 * 30), 28, [Color("ff2fa0"), Color("34e0d0"), Color("ffd23f")][i % 3])
	for x in range(0, 1281, 32):
		draw_line(Vector2(x, 300), Vector2(x, 540), Color(0.15, 0.15, 0.18, 0.5), 2)
	for y in range(300, 541, 40):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.15, 0.15, 0.18, 0.5), 2)
