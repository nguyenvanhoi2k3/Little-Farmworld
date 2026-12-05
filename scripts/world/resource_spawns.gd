class_name ResourceSpawns
extends Node2D
## Lúc vào game: đặt một ResourceNode tại mỗi Marker2D con (kể cả trong nhóm con),
## chọn data theo tên marker (berry_bush_01 → data/resources/berry_bush.tres),
## và đưa vào node Objects (y-sort). Id của mỗi node = tên marker, ổn định giữa các lần lưu.
## Giữ trạng thái mọi node theo id, có to_dict()/from_dict() để lưu game.

const NODE_SCENE: PackedScene = preload("res://scenes/objects/resource_node.tscn")
const KEY_NODES: String = "nodes"

@export_dir var data_dir: String = "res://data/resources/"
@export var objects_path: NodePath = ^"../Objects"

var _nodes: Dictionary = {}
var _states: Dictionary = {}
var _data_cache: Dictionary = {}
var _suffix_regex: RegEx = RegEx.create_from_string("_\\d+$")


func _ready() -> void:
	spawn_all()


## Id loại tài nguyên từ tên marker: bỏ đuôi "_số" (palm_07 → palm).
func data_id_for_marker(marker_name: String) -> StringName:
	return StringName(_suffix_regex.sub(marker_name, ""))


func spawn_all() -> void:
	var objects: Node = get_node_or_null(objects_path)
	if objects == null:
		push_error("ResourceSpawns: không tìm thấy %s" % objects_path)
		return
	for found: Node in find_children("*", "Marker2D", true, false):
		var marker: Marker2D = found as Marker2D
		var id: StringName = StringName(marker.name)
		if _nodes.has(id):
			push_warning("Trùng tên marker tài nguyên '%s'" % id)
			continue
		var data: ResourceNodeData = get_data(data_id_for_marker(marker.name))
		if data == null:
			push_warning("Không có data tài nguyên cho marker '%s'" % marker.name)
			continue
		var node: ResourceNode = NODE_SCENE.instantiate() as ResourceNode
		node.name = marker.name
		node.setup(data, id)
		objects.add_child(node)
		node.global_position = marker.global_position
		node.reset_physics_interpolation()
		node.state_changed.connect(_on_state_changed)
		_nodes[id] = node
		_states[id] = node.to_dict()


func get_data(data_id: StringName) -> ResourceNodeData:
	if _data_cache.has(data_id):
		return _data_cache[data_id]
	var path: String = data_dir.path_join("%s.tres" % data_id)
	var data: ResourceNodeData = null
	if ResourceLoader.exists(path):
		data = load(path) as ResourceNodeData
	_data_cache[data_id] = data
	return data


func get_node_by_id(id: StringName) -> ResourceNode:
	return _nodes.get(id) as ResourceNode


func get_all_nodes() -> Array[ResourceNode]:
	var result: Array[ResourceNode] = []
	for node: ResourceNode in _nodes.values():
		result.append(node)
	return result


func get_state(id: StringName) -> Dictionary:
	return (_states.get(id, {}) as Dictionary).duplicate()


func to_dict() -> Dictionary:
	var nodes: Dictionary = {}
	for id: StringName in _states:
		nodes[String(id)] = (_states[id] as Dictionary).duplicate()
	return {
		KEY_NODES: nodes,
	}


func from_dict(saved: Dictionary) -> void:
	var nodes: Dictionary = saved.get(KEY_NODES, {})
	for key: Variant in nodes:
		var id: StringName = StringName(str(key))
		var state: Variant = nodes[key]
		var node: ResourceNode = get_node_by_id(id)
		if node == null or not state is Dictionary:
			push_warning("Bỏ qua trạng thái tài nguyên không hợp lệ: %s" % key)
			continue
		node.from_dict(state)


func _on_state_changed(node: ResourceNode) -> void:
	_states[node.node_id] = node.to_dict()
