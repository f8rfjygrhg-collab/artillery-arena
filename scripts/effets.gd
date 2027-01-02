extends Node2D
## Explosions animées et sons fabriqués par le code.
var liste = []
var fumees = []
var musique
var anneau = null

func fumee(pos):
	fumees.append([pos, 3])
	son(200.0, 0.6, 1.0)

func tour():
	for f in fumees:
		f[1] -= 1
	fumees = fumees.filter(func(f): return f[1] > 0)

func dans_fumee(pos):
	return fumees.any(func(f): return f[0].distance_to(pos) < 90)

func jouer_musique():
	var notes = [110, 110, 165, 147, 131, 131, 196, 165]
	var temps = 5512
	var data = PackedByteArray()
	data.resize(temps * 16)
	for i in data.size():
		var t = i / 22050.0
		var b = int(i / temps)
		var k = 1.0 - float(i % temps) / temps
		var v = sin(TAU * notes[b % 8] * t) * k * 0.6
		v += sin(TAU * notes[(b + 2) % 8] * 3 * t) * k * k * 0.25
		if b % 2 == 0 and i % temps < 900:
			v += randf_range(-0.3, 0.3)
		data[i] = int(v * 60) & 255
	var wav = AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = data.size()
	musique = AudioStreamPlayer.new()
	musique.stream = wav
	musique.volume_db = -14
	add_child(musique)
	musique.play()

func _ready():
	z_index = 10

func son(hauteur, duree, bruit):
	var n = int(22050 * duree)
	var data = PackedByteArray()
	data.resize(n)
	for i in n:
		var k = 1.0 - float(i) / n
		var v = randf_range(-1, 1) if randf() < bruit else sin(TAU * hauteur * k * i / 22050.0)
		data[i] = int(v * k * 90) & 255
	var wav = AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.data = data
	var p = AudioStreamPlayer.new()
	add_child(p)
	p.stream = wav
	p.finished.connect(p.queue_free)
	p.play()

func exploser(pos, r, couleur):
	liste.append([pos, r, 0.0, couleur])
	son(110.0, 0.45, 0.7)

func _process(delta):
	for e in liste:
		e[2] += delta
	liste = liste.filter(func(e): return e[2] < 0.5)
	queue_redraw()

func _draw():
	if anneau != null:
		draw_arc(anneau, 60, 0, TAU, 40, Color(1, 1, 1, 0.7), 4)
		draw_colored_polygon([anneau + Vector2(-12, -92), anneau + Vector2(12, -92), anneau + Vector2(0, -76)], Color("ffd23f"))
	for f in fumees:
		for i in 9:
			var d = Vector2.from_angle(i * 0.7) * (20 + i * 6)
			draw_circle(f[0] + d, 45, Color(0.75, 0.75, 0.78, 0.9))
	for e in liste:
		var k = e[2] / 0.5
		var c = e[3]
		c.a = 1.0 - k
		draw_circle(e[0], e[1] * (0.4 + k * 0.7), c)
		draw_circle(e[0], e[1] * 0.5 * (1.0 - k), Color(1, 0.95, 0.6))
		for i in 12:
			var d = Vector2.from_angle(i * TAU / 12) * e[1] * k * 1.8
			draw_rect(Rect2(e[0] + d + Vector2(0, 120 * k * k), Vector2(7, 7)), Color(0.35, 0.25, 0.18, 1.0 - k))
