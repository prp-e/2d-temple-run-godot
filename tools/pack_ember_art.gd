extends SceneTree

const SOURCE := "res://art_source/"
const OUTPUT := "res://assets/ember/"

func _initialize() -> void:
	var explorer := Image.load_from_file(SOURCE + "explorer.png")
	var demon := Image.load_from_file(SOURCE + "demon.png")
	var trail := Image.load_from_file(SOURCE + "trail.png")
	if explorer == null or demon == null or trail == null:
		push_error("Missing one or more Emberbound source atlases.")
		quit(1)
		return
	pack_actor(explorer, Vector2i(4, 4), Vector2i(216, 224), "explorer")
	pack_actor(demon, Vector2i(4, 2), Vector2i(392, 296), "demon")
	pack_tile(trail, "coin", Rect2(.09, .12, .15, .26), Vector2i(64, 64))
	pack_tile(trail, "trunk", Rect2(.31, .12, .35, .29), Vector2i(176, 120))
	pack_tile(trail, "fire", Rect2(.68, .06, .30, .36), Vector2i(144, 144))
	pack_tile(trail, "rope", Rect2(.04, .56, .24, .33), Vector2i(208, 128))
	pack_tile(trail, "path", Rect2(.30, .61, .36, .28), Vector2i.ZERO)
	pack_tile(trail, "ferns", Rect2(.66, .61, .34, .29), Vector2i.ZERO)
	quit()

func trim(image: Image) -> Image:
	var first := image.get_size()
	var last := Vector2i.ZERO
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var pixel := image.get_pixel(x, y)
			if pixel.a < 0.10:
				image.set_pixel(x, y, Color.TRANSPARENT)
			else:
				first = first.min(Vector2i(x, y))
				last = last.max(Vector2i(x, y))
	var bounds := Rect2i(first, last - first + Vector2i.ONE)
	assert(bounds.has_area(), "An art cell is empty.")
	return image.get_region(bounds)

func fit_and_align(image: Image, size: Vector2i, limit: Vector2i) -> Image:
	var scale := minf(float(limit.x) / image.get_width(), float(limit.y) / image.get_height())
	var extent := Vector2i(Vector2(image.get_size()) * scale)
	image.resize(extent.x, extent.y, Image.INTERPOLATE_NEAREST)
	var canvas := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(image, Rect2i(Vector2i.ZERO, extent), Vector2i((size.x - extent.x) / 2, size.y - extent.y))
	return canvas

func pack_actor(source: Image, grid: Vector2i, size: Vector2i, basename: String) -> void:
	var canvas := Image.create_empty(size.x * grid.x, size.y * grid.y, false, Image.FORMAT_RGBA8)
	for row in range(grid.y):
		var sprites: Array[Image] = []
		var tallest := 0
		var widest := 0
		for col in range(grid.x):
			var cell := Rect2(float(col) / grid.x, float(row) / grid.y, 1.0 / grid.x, 1.0 / grid.y)
			var sprite := trim(extract(source, cell))
			sprites.append(sprite)
			tallest = maxi(tallest, sprite.get_height())
			widest = maxi(widest, sprite.get_width())
		var height := 252 if basename == "demon" else (57 if row == 2 else 158)
		var scale := minf(float(height) / tallest, float(size.x - 12) / widest)
		for col in range(grid.x):
			var sprite := sprites[col]
			var extent := Vector2i(Vector2(sprite.get_size()) * scale)
			if basename == "explorer" and row == 2:
				extent.x = clampi(roundi(sprite.get_width() * 0.58), 110, 195)
			sprite.resize(extent.x, extent.y, Image.INTERPOLATE_NEAREST)
			var offset := Vector2i((size.x - extent.x) / 2, size.y - extent.y - 5)
			canvas.blit_rect(sprite, Rect2i(Vector2i.ZERO, extent), Vector2i(col, row) * size + offset)
	save(canvas, basename)

func pack_tile(source: Image, name: String, area: Rect2, size: Vector2i) -> void:
	var item := trim(extract(source, area))
	if name == "path":
		item = item.get_region(Rect2i(3, 10, item.get_width() - 6, item.get_height() - 13))
	if size != Vector2i.ZERO:
		var limit := size
		if name == "trunk":
			limit.y = 95
		if name == "coin":
			limit = Vector2i(52, 52)
		item = fit_and_align(item, size, limit)
	save(item, name)

func extract(source: Image, area: Rect2) -> Image:
	var dims := Vector2(source.get_size())
	var result := source.get_region(Rect2i(Vector2i(area.position * dims), Vector2i(area.size * dims)))
	result.convert(Image.FORMAT_RGBA8)
	return result

func save(image: Image, name: String) -> void:
	if image.save_png(OUTPUT + name + ".png") != OK:
		push_error("Could not save " + name)
		quit(1)
