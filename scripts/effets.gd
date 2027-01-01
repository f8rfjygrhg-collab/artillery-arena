extends Node2D
## Explosions animées et sons fabriqués par le code.
var liste = []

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
	for e in liste:
		var k = e[2] / 0.5
		var c = e[3]
		c.a = 1.0 - k
		draw_circle(e[0], e[1] * (0.4 + k * 0.7), c)
		draw_circle(e[0], e[1] * 0.5 * (1.0 - k), Color(1, 0.95, 0.6))
		for i in 12:
			var d = Vector2.from_angle(i * TAU / 12) * e[1] * k * 1.8
			draw_rect(Rect2(e[0] + d + Vector2(0, 120 * k * k), Vector2(7, 7)), Color(0.35, 0.25, 0.18, 1.0 - k))
