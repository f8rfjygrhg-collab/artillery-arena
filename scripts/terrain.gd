extends Node2D
## Terrain destructible : une grille de cases de 4 px, pleines ou vides.
const CASE = 4
var image = Image.create_empty(320, 180, false, Image.FORMAT_RGBA8)
var texture

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for x in 320:
		var haut = int((500.0 + sin(x * 0.035) * 70.0 + sin(x * 0.11) * 18.0) / CASE)
		for y in range(haut, 172):
			image.set_pixel(x, y, Color("d9b38c") if y < haut + 3 else Color("8a6a52"))
	# plateformes
	for r in [Rect2i(72, 95, 45, 7), Rect2i(203, 95, 45, 7), Rect2i(137, 70, 46, 7)]:
		image.fill_rect(r, Color("9aa3ad"))
	texture = ImageTexture.create_from_image(image)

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
