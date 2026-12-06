@tool
class_name Riverbank
extends Node2D
## Bản đồ bãi bồi. Nút "Build map" trong Inspector đọc map_file (ASCII)
## và vẽ lại 4 TileMapLayer. Khi chạy game: đưa Player về PlayerSpawn,
## giới hạn camera khớp kích thước bản đồ, đăng ký làm "thế giới" của Structures
## (kiểm tra địa hình khi đặt công trình) và dựng node công trình từ danh sách của Structures
## vào node Objects (y-sort).

const CAMPFIRE_DATA: StructureData = preload("res://data/structures/campfire.tres")
## Layer va chạm player | structure: có thì không đặt công trình đè lên.
const PLACE_BLOCKER_MASK: int = 2 | 8
## Thu nhỏ vùng kiểm tra va chạm vào trong mỗi cạnh (pixel) để đứng sát mép ô vẫn đặt được.
const PLACE_QUERY_INSET: float = 4.0

@export_file("*.txt") var map_file: String = "res://data/maps/riverbank.txt"
@export_tool_button("Build map", "TileMapLayer") var build_map_action: Callable = build_map

@export_group("Debug")
## Số vật rơi tạo ra mỗi lần bấm F3 (chỉ bản debug).
@export var debug_spawn_count: int = 6
## Bán kính quanh người chơi để đặt vật rơi khi bấm F3 (pixel).
@export var debug_spawn_radius: float = 120.0

var _structure_nodes: Dictionary[int, StructureNode] = {}
var _objects: Node2D
var _player: Player
var _resource_spawns: ResourceSpawns
var _place_shape: RectangleShape2D
var _place_query: PhysicsShapeQueryParameters2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_objects = get_node("Objects") as Node2D
	_resource_spawns = get_node_or_null("ResourceSpawns") as ResourceSpawns
	_place_shape = RectangleShape2D.new()
	_place_query = PhysicsShapeQueryParameters2D.new()
	_place_query.shape = _place_shape
	_place_query.collision_mask = PLACE_BLOCKER_MASK
	Structures.set_world(self)
	Structures.structure_placed.connect(_on_structure_placed)
	Structures.structure_removed.connect(_on_structure_removed)
	Structures.structures_loaded.connect(rebuild_structures)
	rebuild_structures()
	_player = get_node_or_null("Objects/Player") as Player
	if _player == null:
		return
	_player.teleport(get_player_spawn())
	_player.set_camera_bounds(get_map_bounds())


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	if Structures.get_world() == self:
		Structures.set_world(null)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not OS.is_debug_build():
		return
	if event.is_action_pressed(&"debug_spawn_items"):
		spawn_debug_pickups()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"debug_place_campfire"):
		place_debug_campfire()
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


## Đặt ngay một bếp lửa đang cháy ở ô trước mặt người chơi (F5, chỉ bản debug), không tốn item.
func place_debug_campfire() -> bool:
	if _player == null:
		return false
	var anchor: Vector2i = StructurePlacer.front_anchor(CAMPFIRE_DATA, _player.global_position, _player.facing)
	var check: PlaceCheck = Structures.can_place(CAMPFIRE_DATA, anchor)
	if not check.ok:
		_player.show_notice(tr(check.get_reason_key()))
		return false
	return Structures.place(CAMPFIRE_DATA, anchor)


## Node công trình của uid (null nếu chưa dựng).
func get_structure_node(uid: int) -> StructureNode:
	var node: StructureNode = _structure_nodes.get(uid) as StructureNode
	if node != null and not is_instance_valid(node):
		return null
	return node


## Xóa mọi node công trình rồi dựng lại theo danh sách của Structures (vào cảnh, nạp game).
func rebuild_structures() -> void:
	for node: StructureNode in _structure_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	_structure_nodes.clear()
	for uid: int in Structures.get_uids():
		_spawn_structure(uid)


## Lý do địa hình không cho đặt trên cells (NONE nếu được): ngoài bản đồ, nước, bụi rậm.
func get_terrain_block(cells: Array[Vector2i]) -> PlaceCheck.Reason:
	var layers: Dictionary = get_layers()
	var ground: TileMapLayer = layers[AsciiMapBuilder.LAYER_GROUND]
	var water: TileMapLayer = layers[AsciiMapBuilder.LAYER_WATER]
	var blockers: TileMapLayer = layers[AsciiMapBuilder.LAYER_BLOCKERS]
	for cell: Vector2i in cells:
		if water.get_cell_source_id(cell) != -1:
			return PlaceCheck.Reason.WATER
		if blockers.get_cell_source_id(cell) != -1:
			return PlaceCheck.Reason.BUSH
		if ground.get_cell_source_id(cell) == -1:
			return PlaceCheck.Reason.NO_GROUND
	return PlaceCheck.Reason.NONE


## Lý do vật trên bản đồ không cho đặt trong rect (tọa độ thế giới): tài nguyên còn đứng đó,
## người chơi hay công trình đè lên (truy vấn vật lý). Chỉ gọi khi ô xem trước đổi.
func get_object_block(rect: Rect2) -> PlaceCheck.Reason:
	if _resource_spawns != null:
		for node: ResourceNode in _resource_spawns.get_all_nodes():
			if node.occupies_ground() and rect.grow(node.data.collision_radius * 0.5).has_point(node.global_position):
				return PlaceCheck.Reason.OVERLAP
	if _place_query == null or not is_inside_tree():
		return PlaceCheck.Reason.NONE
	var inner: Rect2 = rect.grow(-PLACE_QUERY_INSET)
	_place_shape.size = inner.size
	_place_query.transform = Transform2D(0.0, inner.get_center())
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_place_query, 4)
	var reason: PlaceCheck.Reason = PlaceCheck.Reason.NONE
	for hit: Dictionary in hits:
		if hit.get("collider") is Player:
			return PlaceCheck.Reason.PLAYER
		reason = PlaceCheck.Reason.OVERLAP
	return reason


func _spawn_structure(uid: int) -> StructureNode:
	var data: StructureData = Structures.get_data_of(uid)
	if data == null or data.scene == null:
		push_warning("Không dựng được công trình %d" % uid)
		return null
	var node: StructureNode = data.scene.instantiate() as StructureNode
	if node == null:
		push_error("Scene của công trình '%s' phải có gốc là StructureNode" % data.id)
		return null
	node.setup(data, uid)
	node.name = "%s_%d" % [data.id, uid]
	node.position = _objects.to_local(Structures.footprint_center(data, Structures.get_cell(uid)))
	_objects.add_child(node)
	node.reset_physics_interpolation()
	_structure_nodes[uid] = node
	return node


func _on_structure_placed(uid: int) -> void:
	var node: StructureNode = _spawn_structure(uid)
	if node != null:
		node.play_place_effect()


func _on_structure_removed(uid: int) -> void:
	var node: StructureNode = get_structure_node(uid)
	_structure_nodes.erase(uid)
	if node != null:
		node.play_remove_effect()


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
