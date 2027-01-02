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
const Manette = preload("res://scripts/manette.gd")
var manette
var joy_id = -1
var vise_id = -1
var roue
var roue_pouvoir
var roue_jet
var jet_pris = false
var pause_b
var annonce
var annonce_t = 0.0
var secousse = 0.0
var ecran_l = Vector2(1280, 590)
var vue = Vector2(640, 425)
var zoom = 1.0
var pince = 1.15
var libre = false
var doigts = {}
var barils = []
var saut
var son_b
var n_equipe = 1
var cam
var zoom_actif = true
var caisses = []
var tours = 0
var xp = 0
static var reglages = {"carte": 0, "ia": 1, "format": 0, "p0": 0, "p1": 2, "bleu": 0, "orange": 1, "solo": false}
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
	terrain = Terrain.new()
	add_child(terrain)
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
	saut = bouton(ui, "SAUT", 1140)
	saut.button_down.connect(sauter)
	bouton_pouvoir = bouton(ui, "", 870)
	bouton_pouvoir.size.x = 250
	bouton_pouvoir.button_down.connect(pouvoir)
	choix = bouton(ui, armes[0][0], 960)
	choix.position.y = 10
	choix.size = Vector2(300, 70)
	choix.button_down.connect(changer_arme.bind(choix))
	vent = randf_range(-80, 80)
	son_b = gros(ui, "SON", 840, 10, 110)
	son_b.pressed.connect(couper)
	manette = Manette.new()
	saut.get_parent().add_child(manette)
	gauche.visible = false
	droite.visible = false
	choix.visible = false
	bouton_pouvoir.visible = false
	# menu qui s'ouvre sur le personnage
	roue = GridContainer.new()
	roue.columns = 4
	roue.visible = false
	saut.get_parent().add_child(roue)
	for i in armes.size():
		case_roue(armes[i][0]).pressed.connect(choisir.bind(i))
	roue_pouvoir = case_roue("")
	roue_pouvoir.pressed.connect(activer)
	roue_jet = case_roue("JETPACK (3 s)")
	roue_jet.pressed.connect(decoller)
	pause_b = gros(saut.get_parent(), "II", 900, 10, 100)
	pause_b.pressed.connect(pause)
	annonce = Label.new()
	annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	annonce.add_theme_font_size_override("font_size", 56)
	annonce.add_theme_constant_override("outline_size", 14)
	annonce.add_theme_color_override("font_outline_color", Color("14141c"))
	saut.get_parent().add_child(annonce)
	var sauvegarde = ConfigFile.new()
	if sauvegarde.load("user://save.cfg") == OK:
		xp = sauvegarde.get_value("joueur", "xp", 0)
	menu()

func case_roue(texte):
	var b = Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(270, 82)
	b.add_theme_font_size_override("font_size", 28)
	for etat in ["normal", "hover", "pressed", "disabled"]:
		var fond = StyleBoxFlat.new()
		fond.bg_color = Color("1d2b4f") if etat != "disabled" else Color("3a3a44")
		fond.set_corner_radius_all(14)
		b.add_theme_stylebox_override(etat, fond)
	roue.add_child(b)
	return b

func choisir(i):
	arme = i
	roue.visible = false

func activer():
	pouvoir()
	roue.visible = false

func ouvrir_roue():
	roue.visible = true
	var j = joueurs[actif]
	roue_pouvoir.text = POUVOIRS[j.genre]
	roue_pouvoir.disabled = j.pouvoir_utilise
	roue_jet.disabled = jet_pris
	roue.position = Vector2((ecran_l.x - 1095) / 2, ecran_l.y - 185)

func decoller():
	if humain() and not tir and not jet_pris:
		jet_pris = true
		joueurs[actif].jet = 3.0
		joueurs[actif].position.y -= 6
		effets.son(180.0, 0.6, 0.6)
	roue.visible = false

func annoncer():
	annonce.text = "À toi, " + joueurs[actif].nom + " " + ("BLEU" if equipe == 0 else "ORANGE") + " !"
	annonce_t = 1.6

func fermer(couche):
	couche.queue_free()
	attente = false

func pause():
	if attente or fini:
		return
	attente = true
	depart = null
	joy_id = -1
	vise_id = -1
	manette.tenu = false
	roue.visible = false
	var couche = ecran()
	var fond = couche.get_child(0)
	titre(fond, "PAUSE")
	gros(fond, "REPRENDRE", 440, 180, 400).pressed.connect(fermer.bind(couche))
	gros(fond, "RECOMMENCER", 440, 310, 400).pressed.connect(recharger.bind(true))
	gros(fond, "MENU", 440, 440, 400).pressed.connect(recharger.bind(false))

func tutoriel():
	var s = ConfigFile.new()
	s.load("user://save.cfg")
	if s.get_value("joueur", "tuto", false):
		return
	s.set_value("joueur", "tuto", true)
	s.save("user://save.cfg")
	attente = true
	var couche = ecran()
	var fond = couche.get_child(0)
	titre(fond, "COMMENT JOUER")
	var texte = Label.new()
	texte.text = "Gauche de l'écran : glisse pour marcher\nDroite : glisse en arrière, relâche pour tirer\nTouche ton perso : armes, pouvoir, jetpack\nSAUT deux fois : double saut\nDeux doigts : zoom"
	texte.position = Vector2(300, 160)
	texte.add_theme_font_size_override("font_size", 34)
	fond.add_child(texte)
	gros(fond, "C'EST PARTI", 440, 450, 400).pressed.connect(fermer.bind(couche))

func couper():
	if effets.musique:
		effets.musique.stream_paused = not effets.musique.stream_paused

func gagner(points):
	xp += points
	var sauvegarde = ConfigFile.new()
	sauvegarde.load("user://save.cfg")
	sauvegarde.set_value("joueur", "xp", xp)
	sauvegarde.save("user://save.cfg")

func placer():
	var v = get_viewport().get_visible_rect().size
	if v.y > v.x:   # iPhone debout : on tourne le jeu
		var k = v.y / 1280.0
		get_viewport().global_canvas_transform = Transform2D(PI / 2, Vector2(k, k), 0.0, Vector2(v.x, 0))
		ecran_l = Vector2(1280, v.x / k)
	else:
		get_viewport().global_canvas_transform = Transform2D.IDENTITY
		ecran_l = v
	var bas = ecran_l.y - 135
	gauche.position = Vector2(40, bas)
	droite.position = Vector2(200, bas)
	saut.position = Vector2(ecran_l.x - 180, bas)
	bouton_pouvoir.position = Vector2(ecran_l.x - 450, bas)
	choix.position = Vector2(ecran_l.x - 320, 10)
	son_b.position = Vector2(ecran_l.x - 130, 80)
	pause_b.position = Vector2(ecran_l.x - 245, 80)
	annonce.size.x = ecran_l.x
	annonce.position = Vector2(0, ecran_l.y * 0.18)
	for b in [gauche, droite, saut]:
		b.size = Vector2(140, 115)

func camera(delta):
	placer()
	var mini = max(ecran_l.x / 1280.0, ecran_l.y / 590.0)
	var z = mini
	if not attente and not fini:
		z = mini if depart != null or tir else mini * pince
		if not libre:
			var cible = joueurs[actif].position
			vue = vue.lerp(cible, min(1.0, delta * 5))
	zoom = lerp(zoom, z, min(1.0, delta * 5))
	zoom = max(zoom, mini)
	var demi = ecran_l / (2 * zoom)
	vue.x = clamp(vue.x, demi.x, max(demi.x, 1280 - demi.x))
	vue.y = clamp(vue.y, 130 + demi.y, max(130 + demi.y, 720 - demi.y))
	get_viewport().canvas_transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, ecran_l / 2 - vue * zoom + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * secousse)
	secousse = max(0.0, secousse - delta * 40)

func boum(pos, r, degats):
	terrain.creuser(pos, r)
	effets.exploser(pos, r, Color("ff8a1f"))
	for j in joueurs:
		if j.pv > 0 and pos.distance_to(j.position) < r + 35:
			j.blesser(degats)
	toucher_barils(pos, r)

func toucher_barils(pos, r):
	for b in barils.duplicate():
		if b in barils and pos.distance_to(b) < r + 20:
			barils.erase(b)
			boum(b, 70.0, 30)

func maj_caisses(delta):
	for i in barils.size():
		if not terrain.plein(barils[i].x, barils[i].y + 12) and barils[i].y < 760:
			barils[i].y += 200 * delta
	for i in range(caisses.size() - 1, -1, -1):
		var c = caisses[i]
		if not terrain.plein(c.x, c.y + 10):
			c.y += 120 * delta
		caisses[i] = c
		var prise = c.y > 700
		for j in joueurs:
			if not prise and j.pv > 0 and j.distance(c) < 24:
				if j.pouvoir_utilise and j.pv > 70:
					j.pouvoir_utilise = false
					j.annoncer("POUVOIR !")
				else:
					j.pv = min(100, j.pv + 30)
					j.annoncer("+30")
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
	var y = 165
	for c in [["format", "Format : ", ["1 contre 1", "2 contre 2"]], ["p0", "Bleu : ", NOMS], ["p1", "Orange : ", NOMS], ["carte", "Carte : ", ["Toits", "Vieux-Port", "City Stade"]], ["ia", "IA : ", ["facile", "moyen", "difficile"]], ["bleu", "Bleus : ", NOMS_COULEURS.slice(0, nb)], ["orange", "Orange : ", NOMS_COULEURS.slice(0, nb)]]:
		var b = gros(fond, c[1] + c[2][reglages[c[0]]], x, y, 295)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(cycler.bind(b, c[0], c[1], c[2]))
		x += 308
		if x > 1000:
			x = 30
			y += 90
	gros(fond, "2 JOUEURS", 210, 390, 400).pressed.connect(commencer.bind(false, couche))
	gros(fond, "SOLO contre l'IA", 670, 390, 400).pressed.connect(commencer.bind(true, couche))

func cycler(b, cle, prefixe, noms):
	reglages[cle] = (reglages[cle] + 1) % noms.size()
	b.text = prefixe + noms[reglages[cle]]

func commencer(mode, couche):
	n_equipe = reglages.format + 1
	for camp in 2:
		for i in n_equipe:
			var x = 200 + i * 220 if camp == 0 else 1080 - i * 220
			joueurs.append(creer((reglages["p%d" % camp] + i) % 3, camp, Vector2(x, 200)))
	caisses = [Vector2(520, 200), Vector2(640, 150), Vector2(760, 200)]
	solo = mode
	reglages.solo = mode
	terrain.generer(reglages.carte)
	for j in joueurs:
		j.position.y = 200
		j.couleur_basket = COULEURS[reglages.bleu if j.equipe == 0 else reglages.orange]
	attente = false
	couche.queue_free()
	effets.jouer_musique()
	annoncer()
	tutoriel()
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
	if attente or fini:
		return
	if e is InputEventScreenTouch:
		if not e.pressed:
			doigts.erase(e.index)
			if e.index == joy_id:
				joy_id = -1
				manette.tenu = false
			if e.index == vise_id:
				vise_id = -1
				if depart != null and visee.length() > 30 and humain() and not tir:
					tirer()
				depart = null
			return
		# menu ouvert : on choisit, ou on le ferme en touchant ailleurs
		if roue.visible:
			for b in roue.get_children():
				if b.get_global_rect().has_point(e.position):
					if e.index > 0 and not b.disabled:
						b.pressed.emit()
					return
			roue.visible = false
			return
		for b in [saut, son_b, pause_b]:
			if b.get_global_rect().has_point(e.position):
				if e.index > 0 and b == saut:
					sauter()
				return
		var monde = get_viewport().canvas_transform.affine_inverse() * e.position
		# toucher le nom de l'arme en haut ouvre aussi le menu
		if humain() and not tir and e.position.y < 70 and e.position.x < 800:
			ouvrir_roue()
			return
		if humain() and not tir and joueurs[actif].distance(monde) < 55:
			ouvrir_roue()
		elif e.position.x < ecran_l.x * 0.45:   # gauche : marcher
			if joy_id < 0:
				joy_id = e.index
				manette.poser(e.position)
		elif vise_id < 0 and doigts.is_empty():   # droite : tirer
			if humain() and not tir:
				vise_id = e.index
				depart = e.position
				visee = Vector2.ZERO
				doigts.clear()
		else:   # deux doigts à droite : zoom
			if vise_id >= 0:
				doigts[vise_id] = depart - visee
				vise_id = -1
				depart = null
			doigts[e.index] = e.position
	elif e is InputEventScreenDrag:
		if e.index == joy_id:
			manette.bouger(e.position)
		elif e.index == vise_id:
			visee = (depart - e.position).limit_length(220)
		elif doigts.has(e.index):
			var avant = doigts[e.index]
			doigts[e.index] = e.position
			if doigts.size() == 2:
				for k in doigts:
					if k != e.index:
						var ecart = max(1.0, avant.distance_to(doigts[k]))
						pince = clamp(pince * e.position.distance_to(doigts[k]) / ecart, 1.0, 2.0)
				libre = true
				vue -= (e.position - avant) / (2 * zoom)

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
		secousse = r * 0.22
	for f in leurres.duplicate():
		if f.distance(pos_obus) < r:
			leurres.erase(f)
			f.queue_free()
	for j in joueurs:
		var d = j.distance(pos_obus)
		if d < r and armes[arme][2] > 0:
			j.blesser(int(armes[arme][2] * (1 - d / (r * 1.5))))
			if not armes[arme][8]:
				j.vx = 260.0 if j.position.x > pos_obus.x else -260.0
				j.vy = -380.0
				j.position.y -= 4
	toucher_barils(pos_obus, r)
	fin_obus()

func touche_quelquun(p):
	for j in joueurs + leurres:
		# on ignore le tireur et les leurres de sa propre équipe
		if j == joueurs[actif] or j.pv <= 0 or (j.leurre and j.equipe == equipe):
			continue
		if j.corps().grow(6).has_point(p):
			return true
	return false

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
		if touche_quelquun(p):
			pos_obus = p
			exploser()
			return true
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
	var touche = terrain.plein(p.x, p.y) or touche_quelquun(p)
	if touche:
		exploser()
	return touche

func suivant():
	tir = false
	depart = null
	equipe = 1 - equipe
	for i in n_equipe:
		rang[equipe] = (rang[equipe] + 1) % n_equipe
		actif = equipe * n_equipe + rang[equipe]
		if joueurs[actif].pv > 0:
			break
	joueurs[actif].bouclier = false
	temps = 30.0
	reflexion = 1.5
	libre = false
	joy_id = -1
	vise_id = -1
	manette.tenu = false
	roue.visible = false
	effets.tour()
	jet_pris = false
	joueurs[actif].jet = 0.0
	annoncer()
	tours += 1
	if tours % 2 == 0:
		caisses.append(Vector2(randf_range(100, 1180), 150))
	vent = randf_range(-80, 80)

func _process(delta):
	camera(delta)
	annonce_t -= delta
	annonce.visible = annonce_t > 0 and not attente and not fini
	effets.anneau = null
	if humain() and not fini and not tir and depart == null:
		effets.anneau = joueurs[actif].position + Vector2(0, -38)
	manette.visible = humain() and not fini
	manette.queue_redraw()
	if fini or attente:
		return
	if roue.visible:   # le temps est arrêté pendant le choix
		return
	maj_caisses(delta)
	for f in leurres:
		f.modulate.a = 0.45 if f.equipe == equipe else 1.0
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
		var x = manette.axe()
		joueurs[actif].pousse = Vector2(x, manette.axe_y()).limit_length(1.0)
		if abs(x) > 0.18 and joueurs[actif].jet <= 0:
			libre = false
			joueurs[actif].marcher(sign(x), delta * abs(x))
		if temps <= 0:
			suivant()
	var j = joueurs[actif]
	var nom_arme = armes[arme][0]
	infos.text = "Équipe %s : %s   Temps : %d   Vent : %d" % ["BLEUE" if equipe == 0 else "ORANGE", j.nom, ceil(temps), int(vent)]
	infos.text += "   [ " + nom_arme + " : changer ]"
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
	for b in barils:
		draw_rect(Rect2(b.x - 13, b.y - 22, 26, 34), Color("23233a"))
		draw_rect(Rect2(b.x - 10, b.y - 19, 20, 28), Color("ff3b30"))
		draw_rect(Rect2(b.x - 10, b.y - 8, 20, 6), Color("ffd23f"))
	for c in caisses:
		draw_rect(Rect2(c.x - 17, c.y - 24, 34, 34), Color("14141c"))
		draw_rect(Rect2(c.x - 14, c.y - 21, 28, 28), Color("8e44ff"))
		draw_rect(Rect2(c.x - 3, c.y - 21, 6, 28), Color("ffd23f"))
		draw_rect(Rect2(c.x - 14, c.y - 10, 28, 6), Color("ffd23f"))
		draw_circle(Vector2(c.x - 6, c.y - 26), 6, Color("ffd23f"))
		draw_circle(Vector2(c.x + 6, c.y - 26), 6, Color("ffd23f"))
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
	var t = Time.get_ticks_msec() * 0.001
	for i in 6:
		draw_rect(Rect2(0, 130 + i * 70, 1280, 70), Color("4b3f9e").lerp(Color("ffb067"), i / 5.0))
	draw_circle(Vector2(260, 330), 70, Color("ffe45c"))
	draw_circle(Vector2(760, 760), 330, Color("3aa66b"))
	for r in [Rect2(720, 340, 80, 100), Rect2(795, 270, 36, 170)]:
		draw_rect(r.grow(5), Color("23233a"))
		draw_rect(r, Color("fff0d0"))
	draw_circle(Vector2(813, 252), 18, Color("ffd23f"))
	for i in 12:
		var r = Rect2(i * 112, 430 + i % 3 * 22, 100, 150)
		draw_rect(r.grow(4), Color("23233a"))
		draw_rect(r, [Color("ff7a59"), Color("ffd166"), Color("55d6c2"), Color("ff8fc7")][i % 4])
		for k in 3:
			draw_rect(Rect2(r.position.x + 12 + k * 28, r.position.y + 18, 16, 24), Color("2f4b7c"))
	draw_rect(Rect2(0, 560, 1280, 160), Color("14a8d8"))
	for i in 40:
		draw_arc(Vector2(i * 34 + sin(t * 2 + i) * 8, 580 + i % 5 * 24), 12, 0.4, 2.7, 8, Color.WHITE, 3)
	for i in 4:
		var m = Vector2(fmod(t * 40 + i * 330, 1360) - 40, 200 + i * 35 + sin(t * 3 + i) * 10)
		draw_polyline([m + Vector2(-14, -6), m, m + Vector2(14, -6)], Color.WHITE, 3)
	for i in 33:
		var h = Vector2(i * 40, 190 + sin(i * 0.5) * 14 + sin(t * 4 + i) * 3)
		draw_colored_polygon([h, h + Vector2(22, 0), h + Vector2(11, 22)], [Color("ff3b6b"), Color("ffd23f"), Color("3ddc97")][i % 3])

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
