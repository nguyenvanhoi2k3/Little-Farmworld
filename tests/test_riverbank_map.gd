extends GutTest

const RIVERBANK_SCENE: PackedScene = preload("res://scenes/world/riverbank.tscn")
const MAP_FILE: String = "res://data/maps/riverbank.txt"
const MAP_SIZE: Vector2i = Vector2i(60, 40)
const TILE_SIZE: int = 64
const EXPECTED_MARKERS: Dictionary = {
	&"berry_bush": 8,
	&"snail_bed": 6,
	&"bamboo": 10,
	&"palm": 8,
	&"twig": 12,
	&"stone": 8,
}

var _riverbank: Riverbank


func before_each() -> void:
	_riverbank = add_child_autofree(RIVERBANK_SCENE.instantiate()) as Riverbank


func _map_rows() -> PackedStringArray:
	return AsciiMapBuilder.parse_rows(FileAccess.get_file_as_string(MAP_FILE))


func _cells_with(atlas_coords: Vector2i) -> Array[Vector2i]:
	var ground: TileMapLayer = _riverbank.get_layers()[AsciiMapBuilder.LAYER_GROUND]
	return ground.get_used_cells_by_id(AsciiMapBuilder.SOURCE_ID, atlas_coords)


func test_silt_cells_are_fertile() -> void:
	var silt_cells: Array[Vector2i] = _cells_with(AsciiMapBuilder.TILE_SILT)
	assert_eq(silt_cells.size(), 24, "Mảng phù sa 6x4 ô")
	for cell: Vector2i in silt_cells:
		assert_true(_riverbank.is_cell_fertile(cell), "Ô phù sa %s phải fertile" % cell)


func test_sand_cells_are_not_fertile() -> void:
	var sand_cells: Array[Vector2i] = _cells_with(AsciiMapBuilder.TILE_SAND)
	assert_gt(sand_cells.size(), 0)
	for cell: Vector2i in sand_cells:
		assert_false(_riverbank.is_cell_fertile(cell), "Ô cát %s không fertile" % cell)


func test_player_spawn_is_on_walkable_cell() -> void:
	var cell: Vector2i = _riverbank.world_to_cell(_riverbank.get_player_spawn())
	assert_true(_riverbank.is_cell_walkable(cell), "PlayerSpawn ở ô %s phải đi được" % cell)


func test_player_starts_at_player_spawn() -> void:
	var player: Player = _riverbank.get_node("Objects/Player") as Player
	assert_eq(player.global_position, _riverbank.get_player_spawn())


func test_camera_limits_match_map() -> void:
	var player: Player = _riverbank.get_node("Objects/Player") as Player
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	assert_eq(camera.limit_left, 0)
	assert_eq(camera.limit_top, 0)
	assert_eq(camera.limit_right, MAP_SIZE.x * TILE_SIZE)
	assert_eq(camera.limit_bottom, MAP_SIZE.y * TILE_SIZE)


func test_map_file_is_60_by_40_with_known_symbols() -> void:
	var rows: PackedStringArray = _map_rows()
	assert_eq(AsciiMapBuilder.get_size(rows), MAP_SIZE)
	for y: int in rows.size():
		assert_eq(rows[y].length(), MAP_SIZE.x, "Hàng %d đủ 60 ô" % y)
		for symbol: String in rows[y]:
			assert_true(AsciiMapBuilder.LEGEND.has(symbol), "Ký tự '%s' có trong LEGEND" % symbol)


func test_map_edge_is_closed() -> void:
	for x: int in MAP_SIZE.x:
		assert_false(_riverbank.is_cell_walkable(Vector2i(x, 0)), "Mép trên ô %d bị chặn" % x)
		assert_false(_riverbank.is_cell_walkable(Vector2i(x, MAP_SIZE.y - 1)), "Mép dưới ô %d bị chặn" % x)
	for y: int in MAP_SIZE.y:
		assert_false(_riverbank.is_cell_walkable(Vector2i(0, y)), "Mép trái ô %d bị chặn" % y)
		assert_false(_riverbank.is_cell_walkable(Vector2i(MAP_SIZE.x - 1, y)), "Mép phải ô %d bị chặn" % y)


func test_water_and_bushes_have_collision() -> void:
	var tile_set: TileSet = (_riverbank.get_node("Water") as TileMapLayer).tile_set
	var source: TileSetAtlasSource = tile_set.get_source(AsciiMapBuilder.SOURCE_ID) as TileSetAtlasSource
	var deep: TileData = source.get_tile_data(AsciiMapBuilder.TILE_DEEP_WATER, 0)
	var shallow: TileData = source.get_tile_data(AsciiMapBuilder.TILE_SHALLOW_WATER, 0)
	var bush: TileData = source.get_tile_data(AsciiMapBuilder.TILE_BUSH, 0)
	var sand: TileData = source.get_tile_data(AsciiMapBuilder.TILE_SAND, 0)
	assert_eq(deep.get_collision_polygons_count(0), 1, "Nước sâu chặn (layer water)")
	assert_eq(shallow.get_collision_polygons_count(0), 1, "Nước nông chặn (layer water)")
	assert_eq(bush.get_collision_polygons_count(1), 1, "Bụi rậm chặn (layer world)")
	assert_eq(sand.get_collision_polygons_count(0) + sand.get_collision_polygons_count(1), 0)
	assert_eq(tile_set.get_physics_layer_collision_layer(0), 16, "Physics layer 0 = water")
	assert_eq(tile_set.get_physics_layer_collision_layer(1), 1, "Physics layer 1 = world")


func test_resource_markers_count_and_placement() -> void:
	var counts: Dictionary = {}
	var camp_cell: Vector2i = _riverbank.world_to_cell((_riverbank.get_node("CampSpot") as Marker2D).global_position)
	for marker: Node in _riverbank.get_node("ResourceSpawns").find_children("*", "Marker2D"):
		var spawn: SpawnMarker = marker as SpawnMarker
		assert_not_null(spawn, "%s là SpawnMarker" % marker.name)
		if spawn == null:
			continue
		counts[spawn.resource_id] = int(counts.get(spawn.resource_id, 0)) + 1
		var cell: Vector2i = _riverbank.world_to_cell(spawn.global_position)
		assert_true(_riverbank.is_cell_walkable(cell), "%s nằm trên ô đi được" % spawn.name)
		assert_false(_riverbank.is_cell_fertile(cell), "%s không đè phù sa" % spawn.name)
		assert_ne(cell, camp_cell, "%s không đè CampSpot" % spawn.name)
	assert_eq(counts, EXPECTED_MARKERS)


func test_player_is_y_sorted_in_objects() -> void:
	var objects: Node2D = _riverbank.get_node("Objects") as Node2D
	assert_true(objects.y_sort_enabled)
	assert_not_null(objects.get_node_or_null("Player"))
