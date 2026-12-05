extends SceneTree
## Sinh tileset tạm cho bãi bồi.
## Bước 1 (vẽ ảnh PNG):
##   godot --headless --path . -s scripts/tools/generate_riverbank_tiles.gd
## Bước 2 (chỉ cần khi đổi số ô / collision / custom data; ảnh phải được import trước):
##   godot --headless --path . --import
##   godot --headless --path . -s scripts/tools/generate_riverbank_tiles.gd -- tileset

const TILE_SIZE: int = 64
const TILE_COUNT: int = 9
const PNG_PATH: String = "res://art/placeholder/tiles_riverbank.png"
const TILESET_PATH: String = "res://art/placeholder/tiles_riverbank.tres"
const SEED: int = 20261206

const DEEP_WATER: int = 0
const SHALLOW_WATER: int = 1
const SAND: int = 2
const SILT: int = 3
const GRASS: int = 4
const SPARSE_GRASS: int = 5
const BUSH: int = 6
const PEBBLES: int = 7
const GRASS_TUFT: int = 8

const WATER_PHYSICS_LAYER: int = 0
const WORLD_PHYSICS_LAYER: int = 1
const WATER_COLLISION_BIT: int = 16
const WORLD_COLLISION_BIT: int = 1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("tileset"):
		_build_tileset()
	else:
		_paint_png()
	quit()


func _paint_png() -> void:
	_rng.seed = SEED
	var image: Image = Image.create_empty(
		TILE_SIZE * TILE_COUNT,
		TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))

	_paint_water(image, DEEP_WATER, Color("3f6b63"), Color("5b867a"))
	_paint_water(image, SHALLOW_WATER, Color("74a090"), Color("95bba9"))
	_paint_flat(image, SAND, Color("e6d3a3"), 0.035)
	_paint_flat(image, SILT, Color("8f5f3b"), 0.06)
	_paint_flat(image, GRASS, Color("6fa34a"), 0.05)
	_paint_sparse_grass(image)
	_paint_bush(image)
	_paint_pebbles(image)
	_paint_grass_tuft(image)

	var error: Error = image.save_png(PNG_PATH)
	print("PNG -> ", PNG_PATH, " (", error_string(error), ")")


func _tile_origin(index: int) -> Vector2i:
	return Vector2i(index * TILE_SIZE, 0)


func _paint_flat(image: Image, index: int, base: Color, grain: float) -> void:
	var origin: Vector2i = _tile_origin(index)
	for y: int in range(0, TILE_SIZE, 2):
		for x: int in range(0, TILE_SIZE, 2):
			var color: Color = _grain(base, grain)
			_fill_block(image, origin + Vector2i(x, y), 2, color)


func _paint_water(image: Image, index: int, base: Color, ripple: Color) -> void:
	_paint_flat(image, index, base, 0.03)
	var origin: Vector2i = _tile_origin(index)
	for i: int in 7:
		var start: Vector2i = Vector2i(
			_rng.randi_range(4, TILE_SIZE - 6),
			_rng.randi_range(0, TILE_SIZE - 14)
		)
		var length: int = _rng.randi_range(6, 12)
		for step: int in length:
			_put(image, origin + start + Vector2i(0, step), ripple)
			_put(image, origin + start + Vector2i(1, step), ripple)


func _paint_sparse_grass(image: Image) -> void:
	_paint_flat(image, SPARSE_GRASS, Color("dccd98"), 0.035)
	var origin: Vector2i = _tile_origin(SPARSE_GRASS)
	for y: int in range(0, TILE_SIZE, 4):
		for x: int in range(0, TILE_SIZE, 4):
			if _rng.randf() < 0.3:
				_fill_block(image, origin + Vector2i(x, y), 4, _grain(Color("86ad5a"), 0.08))


func _paint_bush(image: Image) -> void:
	_paint_flat(image, BUSH, Color("2f5a2a"), 0.05)
	var origin: Vector2i = _tile_origin(BUSH)
	for i: int in 9:
		var center: Vector2 = Vector2(
			_rng.randf_range(10.0, TILE_SIZE - 10.0),
			_rng.randf_range(10.0, TILE_SIZE - 10.0)
		)
		_fill_ellipse(image, origin, center, Vector2(9.0, 7.0), _grain(Color("44783a"), 0.06))
	var border: Color = Color("4a2f1a")
	for i: int in TILE_SIZE:
		for t: int in 3:
			_put(image, origin + Vector2i(i, t), border)
			_put(image, origin + Vector2i(i, TILE_SIZE - 1 - t), border)
			_put(image, origin + Vector2i(t, i), border)
			_put(image, origin + Vector2i(TILE_SIZE - 1 - t, i), border)


func _paint_pebbles(image: Image) -> void:
	var origin: Vector2i = _tile_origin(PEBBLES)
	var spots: Array[Vector2] = [
		Vector2(18.0, 22.0),
		Vector2(40.0, 16.0),
		Vector2(30.0, 42.0),
		Vector2(48.0, 44.0),
	]
	for spot: Vector2 in spots:
		var radius: Vector2 = Vector2(_rng.randf_range(4.0, 7.0), _rng.randf_range(3.0, 5.0))
		_fill_ellipse(image, origin, spot, radius + Vector2(1.5, 1.5), Color("5a5a55"))
		_fill_ellipse(image, origin, spot, radius, _grain(Color("a3a39a"), 0.08))


func _paint_grass_tuft(image: Image) -> void:
	var origin: Vector2i = _tile_origin(GRASS_TUFT)
	var roots: Array[Vector2i] = [
		Vector2i(16, 30),
		Vector2i(42, 22),
		Vector2i(30, 50),
	]
	for root: Vector2i in roots:
		for blade: int in 4:
			var offset: int = blade * 3 - 4
			var height: int = _rng.randi_range(7, 12)
			for step: int in height:
				var lean: int = int(float(offset) * float(step) / float(height))
				var pixel: Vector2i = root + Vector2i(offset + lean, -step)
				_put(image, origin + pixel, Color("3f7a2c"))
				_put(image, origin + pixel + Vector2i(1, 0), Color("4f8f38"))


func _grain(base: Color, amount: float) -> Color:
	var shift: float = _rng.randf_range(-amount, amount)
	if _rng.randf() < 0.04:
		shift *= 2.5
	return Color(
		clampf(base.r + shift, 0.0, 1.0),
		clampf(base.g + shift, 0.0, 1.0),
		clampf(base.b + shift, 0.0, 1.0),
		base.a
	)


func _fill_block(image: Image, top_left: Vector2i, block: int, color: Color) -> void:
	for dy: int in block:
		for dx: int in block:
			_put(image, top_left + Vector2i(dx, dy), color)


func _fill_ellipse(image: Image, origin: Vector2i, center: Vector2, radius: Vector2, color: Color) -> void:
	for y: int in TILE_SIZE:
		for x: int in TILE_SIZE:
			var d: Vector2 = (Vector2(x, y) - center) / radius
			if d.length_squared() <= 1.0:
				_put(image, origin + Vector2i(x, y), color)


func _put(image: Image, pixel: Vector2i, color: Color) -> void:
	if pixel.x < 0 or pixel.y < 0:
		return
	if pixel.x >= image.get_width() or pixel.y >= image.get_height():
		return
	image.set_pixelv(pixel, color)


func _build_tileset() -> void:
	var texture: Texture2D = load(PNG_PATH) as Texture2D
	if texture == null:
		push_error("Chưa import được %s, chạy --import trước" % PNG_PATH)
		return

	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(WATER_PHYSICS_LAYER, WATER_COLLISION_BIT)
	tile_set.set_physics_layer_collision_mask(WATER_PHYSICS_LAYER, 0)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(WORLD_PHYSICS_LAYER, WORLD_COLLISION_BIT)
	tile_set.set_physics_layer_collision_mask(WORLD_PHYSICS_LAYER, 0)

	tile_set.add_custom_data_layer()
	tile_set.set_custom_data_layer_name(0, "fertile")
	tile_set.set_custom_data_layer_type(0, TYPE_BOOL)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set.add_source(source, 0)

	var half: float = TILE_SIZE * 0.5
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(-half, -half),
		Vector2(half, -half),
		Vector2(half, half),
		Vector2(-half, half),
	])

	for index: int in TILE_COUNT:
		var coords: Vector2i = Vector2i(index, 0)
		source.create_tile(coords)
		var data: TileData = source.get_tile_data(coords, 0)
		data.set_custom_data("fertile", index == SILT)
		if index == DEEP_WATER or index == SHALLOW_WATER:
			data.add_collision_polygon(WATER_PHYSICS_LAYER)
			data.set_collision_polygon_points(WATER_PHYSICS_LAYER, 0, square)
		elif index == BUSH:
			data.add_collision_polygon(WORLD_PHYSICS_LAYER)
			data.set_collision_polygon_points(WORLD_PHYSICS_LAYER, 0, square)

	var error: Error = ResourceSaver.save(tile_set, TILESET_PATH)
	print("TileSet -> ", TILESET_PATH, " (", error_string(error), ")")
