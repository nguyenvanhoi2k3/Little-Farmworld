extends GutTest

const RIVERBANK_SCENE: PackedScene = preload("res://scenes/world/riverbank.tscn")
const MARKERS: Dictionary = {
	"berry_bush_01": Vector2(100.0, 100.0),
	"bamboo_03": Vector2(400.0, 120.0),
	"stone_12": Vector2(250.0, 300.0),
}


func before_each() -> void:
	PlayerStats.reset()


func _make_spawns() -> ResourceSpawns:
	var root: Node2D = Node2D.new()
	var objects: Node2D = Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	root.add_child(objects)
	var spawns: ResourceSpawns = ResourceSpawns.new()
	spawns.name = "ResourceSpawns"
	var group: Node2D = Node2D.new()
	group.name = "Group"
	spawns.add_child(group)
	for marker_name: String in MARKERS:
		var marker: Marker2D = Marker2D.new()
		marker.name = marker_name
		marker.position = MARKERS[marker_name]
		group.add_child(marker)
	root.add_child(spawns)
	add_child_autofree(root)
	for node: ResourceNode in spawns.get_all_nodes():
		node.spawn_pickups = false
	return spawns


func _harvest(node: ResourceNode) -> void:
	for i: int in node.data.hits_to_harvest:
		node.try_hit(node.data.required_tool, Vector2.ZERO)


func test_data_id_from_marker_name() -> void:
	var spawns: ResourceSpawns = _make_spawns()
	assert_eq(spawns.data_id_for_marker("berry_bush_1"), &"berry_bush")
	assert_eq(spawns.data_id_for_marker("berry_bush_01"), &"berry_bush")
	assert_eq(spawns.data_id_for_marker("palm"), &"palm")


func test_spawns_one_node_per_marker_into_objects() -> void:
	var spawns: ResourceSpawns = _make_spawns()
	var objects: Node = spawns.get_node("../Objects")
	assert_eq(objects.get_child_count(), MARKERS.size())
	for marker_name: String in MARKERS:
		var node: ResourceNode = spawns.get_node_by_id(StringName(marker_name))
		assert_not_null(node, "Có node cho %s" % marker_name)
		if node == null:
			continue
		assert_eq(node.get_parent(), objects, "Nằm trong Objects")
		assert_eq(node.node_id, StringName(marker_name), "Id = tên marker")
		assert_eq(node.global_position, MARKERS[marker_name])
	assert_eq(spawns.get_node_by_id(&"bamboo_03").data.id, &"bamboo")
	assert_eq(spawns.get_node_by_id(&"stone_12").data.id, &"stone")


func test_to_dict_from_dict_keeps_state() -> void:
	var spawns: ResourceSpawns = _make_spawns()
	var bush: ResourceNode = spawns.get_node_by_id(&"berry_bush_01")
	var bamboo: ResourceNode = spawns.get_node_by_id(&"bamboo_03")
	_harvest(bush)
	bush.advance_day()
	bamboo.try_hit(ResourceNodeData.Tool.MACHETE, Vector2.ZERO)
	var saved: Dictionary = spawns.to_dict()
	var from_file: Dictionary = JSON.parse_string(JSON.stringify(saved))

	var loaded: ResourceSpawns = _make_spawns()
	loaded.from_dict(from_file)
	assert_eq(loaded.to_dict(), saved)
	var loaded_bush: ResourceNode = loaded.get_node_by_id(&"berry_bush_01")
	var loaded_bamboo: ResourceNode = loaded.get_node_by_id(&"bamboo_03")
	var loaded_stone: ResourceNode = loaded.get_node_by_id(&"stone_12")
	assert_true(loaded_bush.harvested)
	assert_eq(loaded_bush.days_since_harvest, 1)
	assert_false(loaded_bush.is_interactable())
	assert_eq(loaded_bamboo.hits_left, 2, "Tre đã chém 1 lần còn 2")
	assert_false(loaded_bamboo.harvested)
	assert_false(loaded_stone.harvested)
	assert_eq(loaded_stone.hits_left, 1)


func test_state_dictionary_follows_changes() -> void:
	var spawns: ResourceSpawns = _make_spawns()
	_harvest(spawns.get_node_by_id(&"stone_12"))
	assert_true(bool(spawns.get_state(&"stone_12")["harvested"]))


func test_riverbank_spawns_every_marker() -> void:
	var riverbank: Riverbank = add_child_autofree(RIVERBANK_SCENE.instantiate()) as Riverbank
	var spawns: ResourceSpawns = riverbank.get_node("ResourceSpawns") as ResourceSpawns
	var markers: Array[Node] = spawns.find_children("*", "Marker2D")
	assert_eq(spawns.get_all_nodes().size(), markers.size())
	assert_eq(markers.size(), 52)
	var objects: Node = riverbank.get_node("Objects")
	for node: ResourceNode in spawns.get_all_nodes():
		assert_eq(node.get_parent(), objects)
