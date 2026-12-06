@tool
class_name Riverbank
extends Node2D
## Bản đồ bãi bồi. Nút "Build map" trong Inspector đọc map_file (ASCII)
## và vẽ lại 4 TileMapLayer. Khi chạy game: đưa Player về PlayerSpawn
## và giới hạn camera khớp kích thước bản đồ.

@export_file("*.txt") var map_file: String = "res://data/maps/riverbank.txt"
@export_tool_button("Build map", "TileMapLayer") var build_map_action: Callable = build_map

@export_group("Debug")
## Số vật rơi tạo ra mỗi lần bấm F3 (chỉ bản debug).
@export var debug_spawn_count: int = 6
## Bán kính quanh người chơi để đặt vật rơi khi bấm F3 (pixel).
@export var debug_spawn_radius: float = 120.0
## Trạm chế tạo tạm đặt bằng F5 (chỉ bản debug). TODO việc 1.8: thay bằng bếp lửa thật.
@export var debug_station_scene: PackedScene = preload("res://scenes/objects/debug_station.tscn")
## Khoảng cách từ nhân vật tới chỗ đặt trạm tạm, theo hướng đang nhìn (pixel).
@export var debug_station_distance: float = 64.0

var _debug_station: Node2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var player: Player = get_node_or_null("Objects/Player") as Player
	if player == null:
		return
	player.teleport(get_player_spawn())
	player.set_camera_bounds(get_map_bounds())


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not OS.is_debug_build():
		return
	if event.is_action_pressed(&"debug_spawn_items"):
		spawn_debug_pickups()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"debug_place_station"):
		place_debug_station()
		get_viewport().set_input_as_handled()


## Rải vài vật phẩm ngẫu nhiên quanh người chơi để thử nhặt đồ.
func spawn_debug_pickups() -> void:
	var player: Node2D = get_node_or_null("Objects/Player") as Node2D
	var items: Array[ItemData] = ItemDB.all_items()
	if player == null or items.is_empty():
		return
	for i: int in debug_spawn_count:
		var item: ItemData = items.pick_random()
		var amount: int = randi_range(1, mini(item.max_stack, 5))
		var direction: Vector2 = Vector2.RIGHT.rotated(randf() * TAU)
		var origin: Vector2 = player.global_position + direction * debug_spawn_radius
		Pickup.spawn(item, amount, origin, direction * randf_range(0.3, 1.0))


## Đặt (hoặc dời) trạm chế tạo tạm ngay trước mặt người chơi. TODO việc 1.8: thay bằng bếp lửa thật.
func place_debug_station() -> Node2D:
	var player: Player = get_node_or_null("Objects/Player") as Player
	if player == null or debug_station_scene == null:
		return null
	if _debug_station == null or not is_instance_valid(_debug_station):
		_debug_station = debug_station_scene.instantiate() as Node2D
		get_node("Objects").add_child(_debug_station)
	_debug_station.global_position = player.global_position + player.facing * debug_station_distance
	AudioManager.play_sfx(&"place_structure", _debug_station.global_position)
	return _debug_station


func build_map() -> void:
	if not FileAccess.file_exists(map_file):
		push_error("Không tìm thấy file bản đồ: %s" % map_file)
		return
	var rows: PackedStringArray = AsciiMapBuilder.parse_rows(FileAccess.get_file_as_string(map_file))
	var unknown_count: int = AsciiMapBuilder.build(rows, get_layers())
	var size: Vector2i = AsciiMapBuilder.get_size(rows)
	print("Build map: %d x %d ô, %d ký tự lạ" % [size.x, size.y, unknown_count])
	if Engine.is_editor_hint():
		var editor_interface: Object = Engine.get_singleton(&"EditorInterface")
		if editor_interface != null:
			editor_interface.call(&"mark_scene_as_unsaved")


func get_layers() -> Dictionary:
	return {
		AsciiMapBuilder.LAYER_WATER: get_node("Water") as TileMapLayer,
		AsciiMapBuilder.LAYER_GROUND: get_node("Ground") as TileMapLayer,
		AsciiMapBuilder.LAYER_DETAILS: get_node("Details") as TileMapLayer,
		AsciiMapBuilder.LAYER_BLOCKERS: get_node("Blockers") as TileMapLayer,
	}


## Vùng bản đồ (tọa độ thế giới) gộp từ mọi ô đã vẽ của các TileMapLayer.
func get_map_bounds() -> Rect2:
	var bounds: Rect2 = Rect2()
	var has_bounds: bool = false
	for layer: TileMapLayer in get_layers().values():
		var used: Rect2i = layer.get_used_rect()
		if not used.has_area():
			continue
		var tile_size: Vector2 = Vector2(layer.tile_set.tile_size)
		var layer_rect: Rect2 = Rect2(
			layer.global_position + Vector2(used.position) * tile_size,
			Vector2(used.size) * tile_size
		)
		bounds = layer_rect if not has_bounds else bounds.merge(layer_rect)
		has_bounds = true
	return bounds


func get_player_spawn() -> Vector2:
	return (get_node("PlayerSpawn") as Marker2D).global_position


## Ô có đi được không: có nền, không có nước và không có vật chặn.
func is_cell_walkable(cell: Vector2i) -> bool:
	var layers: Dictionary = get_layers()
	var ground: TileMapLayer = layers[AsciiMapBuilder.LAYER_GROUND]
	var water: TileMapLayer = layers[AsciiMapBuilder.LAYER_WATER]
	var blockers: TileMapLayer = layers[AsciiMapBuilder.LAYER_BLOCKERS]
	if ground.get_cell_source_id(cell) == -1:
		return false
	return water.get_cell_source_id(cell) == -1 and blockers.get_cell_source_id(cell) == -1


## Ô phù sa trồng được (custom data "fertile" của layer Ground).
func is_cell_fertile(cell: Vector2i) -> bool:
	var ground: TileMapLayer = get_layers()[AsciiMapBuilder.LAYER_GROUND]
	var data: TileData = ground.get_cell_tile_data(cell)
	if data == null:
		return false
	return bool(data.get_custom_data("fertile"))


func world_to_cell(world_position: Vector2) -> Vector2i:
	var ground: TileMapLayer = get_layers()[AsciiMapBuilder.LAYER_GROUND]
	return ground.local_to_map(ground.to_local(world_position))
