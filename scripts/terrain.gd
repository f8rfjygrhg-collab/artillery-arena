extends Node2D
## Sol en colonnes : chaque valeur est la hauteur (y) de la surface.
const PAS = 4
var sol = []

func _ready():
	for i in 320:
		sol.append(500.0 + sin(i * 0.035) * 70.0 + sin(i * 0.11) * 18.0)

func hauteur(x):
	return sol[clampi(int(x / PAS), 0, sol.size() - 1)]

func creuser(c, r):
	for i in sol.size():
		var dx = i * PAS - c.x
		if abs(dx) < r:
			var dy = sqrt(r * r - dx * dx)
			if c.y + dy > sol[i] and c.y - dy < sol[i] + 40:
				sol[i] = min(c.y + dy, 720.0)
	queue_redraw()

func _draw():
	for i in sol.size():
		draw_rect(Rect2(i * PAS, sol[i], PAS, 720 - sol[i]), Color("8a6a52"))
		draw_rect(Rect2(i * PAS, sol[i], PAS, min(8.0, 720 - sol[i])), Color("d9b38c"))
