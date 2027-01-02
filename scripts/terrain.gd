extends Node2D
## Terrain destructible : une grille de cases de 4 px, pleines ou vides.
const CASE = 4
var image = Image.create_empty(320, 180, false, Image.FORMAT_RGBA8)
var texture

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	generer(0)

func generer(carte):
	image.fill(Color(0, 0, 0, 0))
	if carte == 0:   # Les Toits
		for t in [[5, 35, 120], [48, 34, 105], [87, 33, 125], [130, 60, 112], [204, 33, 128], [241, 36, 100], [285, 32, 118]]:
			image.fill_rect(Rect2i(t[0], t[2], t[1], 172 - t[2]), Color("b5705a"))
			image.fill_rect(Rect2i(t[0], t[2], t[1], 3), Color("e0a27c"))
		image.fill_rect(Rect2i(137, 70, 46, 6), Color("9aa3ad"))
	elif carte == 1:  # Le Vieux-Port
		for r in [Rect2i(0, 115, 118, 57), Rect2i(202, 115, 118, 57)]:
			image.fill_rect(r, Color("a99b8a"))
			image.fill_rect(Rect2i(r.position.x, 115, 118, 3), Color("d8cbb5"))
		for r in [Rect2i(128, 140, 28, 8), Rect2i(164, 140, 28, 8), Rect2i(140, 85, 40, 5)]:
			image.fill_rect(r, Color("f1efe8"))
	else:            # Le City Stade
		image.fill_rect(Rect2i(0, 135, 320, 37), Color("3f7d5a"))
		image.fill_rect(Rect2i(0, 135, 320, 3), Color("e8e8e8"))
		for r in [Rect2i(112, 105, 5, 30), Rect2i(203, 105, 5, 30), Rect2i(35, 100, 40, 4), Rect2i(245, 100, 40, 4), Rect2i(140, 80, 40, 4)]:
			image.fill_rect(r, Color("9aa3ad"))
	texture = ImageTexture.create_from_image(image)
	queue_redraw()

func plein(x, y):
	if x < 0 or x >= 1280 or y < 0 or y >= 720:
		return false
	return image.get_pixel(int(x / CASE), int(y / CASE)).a > 0.5

func creuser(c, r):
	var centre = c / CASE
	var rayon = r / CASE
	for x in range(max(0, int(centre.x - rayon)), min(320, int(centre.x + rayon) + 1)):
		for y in range(max(0, int(centre.y - rayon)), min(180, int(centre.y + rayon) + 1)):
			if Vector2(x, y).distance_to(centre) <= rayon:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	texture.update(image)
	queue_redraw()

func _draw():
	draw_texture_rect(texture, Rect2(0, 0, 1280, 720), false)
	draw_rect(Rect2(0, 690, 1280, 30), Color("2b6f9e"))
