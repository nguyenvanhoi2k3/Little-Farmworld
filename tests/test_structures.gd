extends GutTest

const RIVERBANK_SCENE: PackedScene = preload("res://scenes/world/riverbank.tscn")
const CAMPFIRE_DATA: CampfireData = preload("res://data/structures/campfire.tres")
const TENT_DATA: StructureData = preload("res://data/structures/tent.tres")
const TWIG: ItemData = preload("res://data/items/twig.tres")
const STONE: ItemData = preload("res://data/items/stone.tres")
const BAMBOO: ItemData = preload("res://data/items/bamboo.tres")
const PALM_LEAF: ItemData = preload("res://data/items/palm_leaf.tres")
const BAMBOO_ROPE: ItemData = preload("res://data/items/bamboo_rope.tres")
const RAW_SNAIL: ItemData = preload("res://data/items/raw_snail.tres")
const GRILLED_SNAIL: ItemData = preload("res://data/items/grilled_snail.tres")
const SNAIL_RECIPE: RecipeData = preload("res://data/recipes/grilled_snail.tres")
## Ô trống phải cách tài nguyên gần nhất ít nhất chừng này (pixel).
const FREE_RADIUS: float = 160.0

var _riverbank: Riverbank
var _player: Player


func before_each() -> void:
	TranslationServer.set_locale("vi")
	Structures.reset()
	Inventory.clear()
	Crafting.reset()
	PlayerStats.reset()


func after_each() -> void:
	_riverbank = null
	_player = null
	Crafting.set_crafter(null)
	Crafting.reset()
	Structures.reset()
	Inventory.give_starting_items()
	Inventory.select_hotbar(0)


func _load_world() -> void:
	_riverbank = add_child_autofree(RIVERBANK_SCENE.instantiate()) as Riverbank
	_player = _riverbank.get_node("Objects/Player") as Player


## Bếp lửa đặt qua Structures (không cần bản đồ) và node dựng tay ở position.
func _spawn_campfire(anchor: Vector2i, position: Vector2 = Vector2.ZERO) -> Campfire:
	assert_true(Structures.place(CAMPFIRE_DATA, anchor), "Đặt được bếp ở %s" % anchor)
	var campfire: Campfire = CAMPFIRE_DATA.scene.instantiate() as Campfire
	campfire.setup(CAMPFIRE_DATA, Structures.get_at(anchor))
	campfire.position = position
	add_child_autofree(campfire)
	return campfire


func _layer(layer_name: StringName) -> TileMapLayer:
	return _riverbank.get_layers()[layer_name] as TileMapLayer


func _cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * Structures.CELL_SIZE


func _is_far_from_objects(cell: Vector2i) -> bool:
	var center: Vector2 = _cell_center(cell)
	if center.distance_to(_player.global_position) < FREE_RADIUS:
		return false
	var spawns: ResourceSpawns = _riverbank.get_node("ResourceSpawns") as ResourceSpawns
	for node: ResourceNode in spawns.get_all_nodes():
		if node.global_position.distance_to(center) < FREE_RADIUS:
			return false
	return true


## Ô đầu tiên trên layer Ground có ô atlas atlas_coords, không có chi tiết/vật chặn/nước,
## và cách xa tài nguyên lẫn người chơi.
func _find_free_ground(atlas_coords: Vector2i) -> Vector2i:
	var ground: TileMapLayer = _layer(AsciiMapBuilder.LAYER_GROUND)
	var details: TileMapLayer = _layer(AsciiMapBuilder.LAYER_DETAILS)
	var blockers: TileMapLayer = _layer(AsciiMapBuilder.LAYER_BLOCKERS)
	var water: TileMapLayer = _layer(AsciiMapBuilder.LAYER_WATER)
	for cell: Vector2i in ground.get_used_cells():
		if ground.get_cell_atlas_coords(cell) != atlas_coords:
			continue
		if details.get_cell_source_id(cell) != -1 or blockers.get_cell_source_id(cell) != -1:
			continue
		if water.get_cell_source_id(cell) != -1 or not _is_far_from_objects(cell):
			continue
		return cell
	fail_test("Không tìm thấy ô %s trống" % atlas_coords)
	return Vector2i.ZERO


## Ô neo đầu tiên dựng được lều, cách xa tài nguyên và người chơi.
func _find_tent_anchor() -> Vector2i:
	for cell: Vector2i in _layer(AsciiMapBuilder.LAYER_GROUND).get_used_cells():
		if _is_far_from_objects(cell) and Structures.can_place(TENT_DATA, cell).ok:
			return cell
	fail_test("Không có chỗ dựng lều")
	return Vector2i.ZERO


func _pickup_total(item: ItemData) -> int:
	var total: int = 0
	for child: Node in _riverbank.get_node("Objects").get_children():
		var pickup: Pickup = child as Pickup
		if pickup != null and not pickup.is_queued_for_deletion() and pickup.item == item:
			total += pickup.qty
	return total


func test_structure_data_files() -> void:
	assert_eq(StructureDB.get_data(&"campfire"), CAMPFIRE_DATA)
	assert_eq(StructureDB.get_data(&"tent"), TENT_DATA)
	assert_eq(CAMPFIRE_DATA.footprint, Vector2i(1, 1))
	assert_eq(TENT_DATA.footprint, Vector2i(2, 2))
	assert_eq(TENT_DATA.max_count, 1)
	assert_eq(CAMPFIRE_DATA.burn_minutes, 1200.0)
	assert_eq(StructureDB.for_item(ItemDB.get_item(&"campfire")), CAMPFIRE_DATA, "Item bếp lửa → công trình bếp lửa")
	assert_eq(StructureDB.for_item(ItemDB.get_item(&"tent")), TENT_DATA)
	assert_null(StructureDB.for_item(TWIG), "Cành khô không đặt xuống được")
	assert_eq(TENT_DATA.get_cells(Vector2i(3, 4)), [
		Vector2i(3, 4),
		Vector2i(4, 4),
		Vector2i(3, 5),
		Vector2i(4, 5),
	] as Array[Vector2i])


func test_can_place_rejects_water_and_bush() -> void:
	_load_world()
	var water: Vector2i = _layer(AsciiMapBuilder.LAYER_WATER).get_used_cells()[0]
	var bush: Vector2i = _layer(AsciiMapBuilder.LAYER_BLOCKERS).get_used_cells()[0]
	assert_eq(Structures.can_place(CAMPFIRE_DATA, water).reason, PlaceCheck.Reason.WATER)
	assert_eq(Structures.can_place(CAMPFIRE_DATA, bush).reason, PlaceCheck.Reason.BUSH)
	assert_eq(Structures.can_place(CAMPFIRE_DATA, Vector2i(-50, -50)).reason, PlaceCheck.Reason.NO_GROUND)
	assert_false(Structures.place(CAMPFIRE_DATA, water), "Không đặt trên nước")
	assert_eq(Structures.get_uids().size(), 0)


func test_can_place_on_sand_and_grass() -> void:
	_load_world()
	await wait_physics_frames(2)
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	var grass: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_GRASS)
	assert_true(Structures.can_place(CAMPFIRE_DATA, sand).ok, "Đặt bếp trên cát được")
	assert_true(Structures.can_place(CAMPFIRE_DATA, grass).ok, "Đặt bếp trên cỏ được")
	assert_true(Structures.place(CAMPFIRE_DATA, sand))
	var node: StructureNode = _riverbank.get_structure_node(Structures.get_at(sand))
	assert_not_null(node, "Riverbank dựng node khi có công trình mới")
	assert_eq(node.get_parent(), _riverbank.get_node("Objects"), "Nằm trong Objects (y-sort)")
	assert_eq(node.global_position, _cell_center(sand), "Gốc ở tâm ô")


func test_can_place_rejects_resource_node() -> void:
	_load_world()
	var spawns: ResourceSpawns = _riverbank.get_node("ResourceSpawns") as ResourceSpawns
	var stone: ResourceNode = spawns.get_node_by_id(&"stone_01")
	var cell: Vector2i = Structures.world_to_cell(stone.global_position)
	assert_eq(Structures.can_place(CAMPFIRE_DATA, cell).reason, PlaceCheck.Reason.OVERLAP)


func test_can_place_rejects_other_structure() -> void:
	_load_world()
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	assert_true(Structures.place(CAMPFIRE_DATA, sand))
	await wait_physics_frames(2)
	var check: PlaceCheck = Structures.can_place(CAMPFIRE_DATA, sand)
	assert_false(check.ok)
	assert_eq(check.reason, PlaceCheck.Reason.OVERLAP)
	assert_eq(check.get_reason_key(), "PLACE_BLOCKED_OVERLAP")
	assert_eq(
		Structures.can_place(TENT_DATA, sand - Vector2i(1, 1)).reason,
		PlaceCheck.Reason.OVERLAP,
		"Lều 2x2 chồng lên ô bếp"
	)


func test_can_place_rejects_player() -> void:
	_load_world()
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	_player.teleport(_cell_center(sand) + Vector2(0.0, 12.0))
	await wait_physics_frames(3)
	assert_eq(Structures.can_place(CAMPFIRE_DATA, sand).reason, PlaceCheck.Reason.PLAYER)


func test_second_tent_fails_with_max_count() -> void:
	assert_true(Structures.place(TENT_DATA, Vector2i(0, 0)))
	var check: PlaceCheck = Structures.can_place(TENT_DATA, Vector2i(10, 10))
	assert_false(check.ok)
	assert_eq(check.reason, PlaceCheck.Reason.MAX_COUNT)
	assert_ne(tr(check.get_reason_key()), check.get_reason_key(), "Có chữ dịch cho lý do")
	assert_false(Structures.place(TENT_DATA, Vector2i(10, 10)))
	assert_eq(Structures.count_of(&"tent"), 1)
	assert_true(Structures.place(CAMPFIRE_DATA, Vector2i(10, 10)), "Bếp không giới hạn số lượng")
	assert_true(Structures.place(CAMPFIRE_DATA, Vector2i(12, 10)))


func test_placed_campfire_burns_then_goes_out() -> void:
	var campfire: Campfire = _spawn_campfire(Vector2i.ZERO)
	assert_true(campfire.is_station_active(), "Vừa đặt là đang cháy")
	assert_true(campfire.is_in_group(Crafting.STATION_GROUP))
	assert_eq(campfire.get_station_id(), &"campfire")
	assert_eq(campfire.get_fuel(), CAMPFIRE_DATA.burn_minutes)
	GameClock.time_ticked.emit(7, 0)
	assert_eq(campfire.get_fuel(), CAMPFIRE_DATA.burn_minutes - GameClock.TICK_MINUTES, "Trừ theo time_ticked")
	Structures.advance_minutes(CAMPFIRE_DATA.burn_minutes - GameClock.TICK_MINUTES - 1.0)
	assert_true(campfire.is_station_active(), "Còn 1 phút vẫn cháy")
	watch_signals(Structures)
	Structures.advance_minutes(1.0)
	assert_false(campfire.is_burning(), "Hết burn_minutes thì tắt")
	assert_false(campfire.is_station_active())
	assert_signal_emitted_with_parameters(Structures, "structure_state_changed", [campfire.uid])
	assert_eq(campfire.get_interact_prompt(null)[InteractPrompt.KEY_TEXT], tr("PROMPT_HOLD_DISMANTLE").format({"action": tr("CAMPFIRE_LIGHT")}))
	assert_false(campfire.needs_dismantle_confirm(), "Bếp tắt thì tháo không cần hỏi lại")


func test_relight_costs_exactly_two_twigs() -> void:
	var campfire: Campfire = _spawn_campfire(Vector2i.ZERO)
	Structures.advance_minutes(CAMPFIRE_DATA.burn_minutes)
	assert_false(campfire.is_burning())
	Inventory.add(TWIG, 1)
	assert_eq(campfire.try_feed(), Campfire.FeedResult.NO_FUEL, "Thiếu cành thì không nhóm được")
	assert_eq(Inventory.count(TWIG), 1, "Không trừ cành")
	assert_false(campfire.is_burning())
	Inventory.add(TWIG, 2)
	assert_eq(campfire.try_feed(), Campfire.FeedResult.LIT)
	assert_eq(Inventory.count(TWIG), 1, "Nhóm lại tốn đúng 2 cành")
	assert_true(campfire.is_station_active())
	assert_eq(campfire.get_fuel(), CAMPFIRE_DATA.burn_minutes)


func test_feeding_burning_fire_adds_time_up_to_two_days() -> void:
	var campfire: Campfire = _spawn_campfire(Vector2i.ZERO)
	Structures.advance_minutes(300.0)
	Inventory.add(TWIG, 6)
	assert_eq(campfire.try_feed(), Campfire.FeedResult.FED)
	assert_eq(campfire.get_fuel(), CAMPFIRE_DATA.burn_minutes - 300.0 + CAMPFIRE_DATA.feed_minutes)
	assert_eq(campfire.try_feed(), Campfire.FeedResult.FED)
	assert_eq(campfire.get_fuel(), CAMPFIRE_DATA.max_burn_minutes, "Tối đa 2 ngày game")
	assert_eq(campfire.try_feed(), Campfire.FeedResult.FULL)
	assert_eq(Inventory.count(TWIG), 2, "Đầy củi thì không trừ cành")


func test_grilled_snail_needs_burning_campfire() -> void:
	var crafter: Node2D = Node2D.new()
	add_child_autofree(crafter)
	crafter.global_position = Vector2(500.0, 500.0)
	Crafting.set_crafter(crafter)
	var campfire: Campfire = _spawn_campfire(Vector2i.ZERO, crafter.global_position + Vector2(48.0, 0.0))
	Inventory.add(RAW_SNAIL, 2)
	assert_true(Crafting.craft(SNAIL_RECIPE), "Nướng được khi đứng gần bếp đang cháy")
	assert_eq(Inventory.count(GRILLED_SNAIL), 1)
	Structures.advance_minutes(CAMPFIRE_DATA.burn_minutes)
	assert_false(campfire.is_station_active())
	assert_eq(Crafting.get_fail_reason(SNAIL_RECIPE), Crafting.FailReason.NO_STATION)
	assert_false(Crafting.craft(SNAIL_RECIPE), "Bếp đã tắt thì không nướng được")
	assert_eq(Inventory.count(RAW_SNAIL), 1)


func test_refund_amounts() -> void:
	var campfire_refund: Array[Dictionary] = Structures.get_refund(CAMPFIRE_DATA)
	assert_eq(campfire_refund.size(), 2)
	assert_eq(campfire_refund[0][Inventory.KEY_ITEM], TWIG)
	assert_eq(int(campfire_refund[0][Inventory.KEY_QTY]), 2, "4 cành × 0,5")
	assert_eq(campfire_refund[1][Inventory.KEY_ITEM], STONE)
	assert_eq(int(campfire_refund[1][Inventory.KEY_QTY]), 1, "3 đá × 0,5 làm tròn xuống")
	var tent_refund: Array[Dictionary] = Structures.get_refund(TENT_DATA)
	assert_eq(tent_refund.size(), 3)
	assert_eq(tent_refund[0][Inventory.KEY_ITEM], BAMBOO)
	assert_eq(int(tent_refund[0][Inventory.KEY_QTY]), 3)
	assert_eq(tent_refund[1][Inventory.KEY_ITEM], PALM_LEAF)
	assert_eq(int(tent_refund[1][Inventory.KEY_QTY]), 5)
	assert_eq(tent_refund[2][Inventory.KEY_ITEM], BAMBOO_ROPE)
	assert_eq(int(tent_refund[2][Inventory.KEY_QTY]), 2)
	var stingy: StructureData = CAMPFIRE_DATA.duplicate() as StructureData
	stingy.dismantle_refund_ratio = 0.1
	var stingy_refund: Array[Dictionary] = Structures.get_refund(stingy)
	assert_eq(stingy_refund.size(), 1, "Món phụ làm tròn về 0 thì bỏ")
	assert_eq(stingy_refund[0][Inventory.KEY_ITEM], TWIG)
	assert_eq(int(stingy_refund[0][Inventory.KEY_QTY]), 1, "Món chính tối thiểu 1")


func test_dismantle_drops_refund_and_asks_again_for_burning_fire() -> void:
	_load_world()
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	assert_true(Structures.place(CAMPFIRE_DATA, sand))
	var uid: int = Structures.get_at(sand)
	var campfire: Campfire = _riverbank.get_structure_node(uid) as Campfire
	assert_true(campfire.needs_dismantle_confirm(), "Bếp đang cháy thì hỏi lại")
	assert_false(_player.try_dismantle(campfire), "Lần đầu chỉ hỏi lại")
	assert_true(Structures.has_structure(uid))
	assert_true(_player.try_dismantle(campfire), "Giữ lần nữa thì dập lửa và tháo")
	assert_false(Structures.has_structure(uid))
	assert_eq(Structures.get_at(sand), Structures.NO_UID, "Ô trống lại")
	assert_eq(_pickup_total(TWIG), 2, "Hoàn 2 cành")
	assert_eq(_pickup_total(STONE), 1, "Hoàn 1 đá")


func test_dismantle_tent_refund() -> void:
	_load_world()
	var anchor: Vector2i = _find_tent_anchor()
	assert_true(Structures.place(TENT_DATA, anchor))
	var tent: Tent = _riverbank.get_structure_node(Structures.get_at(anchor)) as Tent
	assert_false(tent.needs_dismantle_confirm())
	assert_true(_player.try_dismantle(tent))
	assert_eq(_pickup_total(BAMBOO), 3)
	assert_eq(_pickup_total(PALM_LEAF), 5)
	assert_eq(_pickup_total(BAMBOO_ROPE), 2)


func test_tent_interact_emits_signal() -> void:
	_load_world()
	var anchor: Vector2i = _find_tent_anchor()
	assert_true(Structures.place(TENT_DATA, anchor))
	var uid: int = Structures.get_at(anchor)
	var tent: Tent = _riverbank.get_structure_node(uid) as Tent
	assert_eq(tent.global_position, Vector2(anchor + Vector2i.ONE) * Structures.CELL_SIZE, "Gốc lều ở tâm vùng 2x2")
	watch_signals(Structures)
	tent.interact(_player)
	assert_signal_emitted_with_parameters(Structures, "tent_used", [uid])
	assert_eq(tent.get_interact_prompt(null)[InteractPrompt.KEY_ACTION], &"interact")
	assert_eq(tent.get_interact_prompt(null)[InteractPrompt.KEY_TEXT], tr("PROMPT_HOLD_DISMANTLE").format({"action": tr("ACTION_SLEEP")}))


func test_save_and_load_rebuilds_positions_and_fire_state() -> void:
	_load_world()
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	var grass: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_GRASS)
	assert_true(Structures.place(CAMPFIRE_DATA, sand))
	assert_true(Structures.place(CAMPFIRE_DATA, grass))
	var lit_uid: int = Structures.get_at(sand)
	var out_uid: int = Structures.get_at(grass)
	Structures.advance_minutes(400.0)
	Structures.set_state(out_uid, {CampfireData.KEY_FUEL: 0.0})
	var saved: Dictionary = Structures.to_dict()
	var json: Dictionary = JSON.parse_string(JSON.stringify(saved))
	Structures.reset()
	assert_eq(Structures.get_uids().size(), 0)
	Structures.from_dict(json)
	assert_eq(Structures.to_dict(), saved, "Nạp lại giống hệt (qua JSON)")
	assert_eq(Structures.get_cell(lit_uid), sand)
	assert_eq(Structures.get_at(grass), out_uid)
	var lit: Campfire = _riverbank.get_structure_node(lit_uid) as Campfire
	var out: Campfire = _riverbank.get_structure_node(out_uid) as Campfire
	assert_not_null(lit, "Dựng lại node sau khi nạp")
	assert_not_null(out)
	assert_eq(lit.global_position, _cell_center(sand), "Đúng vị trí")
	assert_eq(out.global_position, _cell_center(grass))
	assert_true(lit.is_station_active(), "Bếp đang cháy vẫn cháy")
	assert_eq(lit.get_fuel(), CAMPFIRE_DATA.burn_minutes - 400.0, "Đúng nhiên liệu còn lại")
	assert_false(out.is_station_active(), "Bếp đã tắt vẫn tắt")
	assert_false(Structures.place(CAMPFIRE_DATA, sand), "Ô đã có bếp sau khi nạp")
	assert_eq(int(saved[Structures.KEY_NEXT_UID]), out_uid + 1, "Lưu cả uid kế tiếp để uid mới không trùng")


func test_front_and_mouse_anchor() -> void:
	var feet: Vector2 = Vector2(10.5, 10.5) * Structures.CELL_SIZE
	assert_eq(StructurePlacer.front_anchor(CAMPFIRE_DATA, feet, Vector2.RIGHT), Vector2i(11, 10))
	assert_eq(StructurePlacer.front_anchor(CAMPFIRE_DATA, feet, Vector2.UP), Vector2i(10, 9))
	assert_eq(StructurePlacer.front_anchor(TENT_DATA, feet, Vector2.UP), Vector2i(10, 8), "Lều nằm trọn phía trên")
	assert_eq(StructurePlacer.front_anchor(TENT_DATA, feet, Vector2.LEFT), Vector2i(8, 10))
	assert_eq(StructurePlacer.front_anchor(TENT_DATA, feet, Vector2.DOWN), Vector2i(10, 11))
	var near_mouse: Vector2 = Vector2(12.3, 9.6) * Structures.CELL_SIZE
	assert_eq(StructurePlacer.mouse_anchor(CAMPFIRE_DATA, near_mouse, feet, 3), Vector2i(12, 9), "Ô dưới con trỏ")
	var far_mouse: Vector2 = Vector2(30.0, 10.5) * Structures.CELL_SIZE
	assert_eq(StructurePlacer.mouse_anchor(CAMPFIRE_DATA, far_mouse, feet, 3), Vector2i(13, 10), "Xa quá thì dừng ở 3 ô")


func test_placement_mode_places_and_uses_one_item() -> void:
	_load_world()
	var hints: KeyHints = _riverbank.get_node("HUD/KeyHints") as KeyHints
	var placer: StructurePlacer = _player.get_placer()
	assert_false(placer.is_active())
	assert_false(hints.is_place_hint_shown())
	var sand: Vector2i = _find_free_ground(AsciiMapBuilder.TILE_SAND)
	_player.teleport(_cell_center(sand - Vector2i(0, 1)))
	_player.facing = Vector2.DOWN
	await wait_physics_frames(2)
	Inventory.set_slot(3, ItemDB.get_item(&"campfire"), 2)
	Inventory.select_hotbar(3)
	assert_true(placer.is_active(), "Cầm bếp lửa thì vào chế độ đặt")
	assert_true(Structures.is_placing())
	assert_true(hints.is_place_hint_shown(), "Hiện gợi ý đặt ở góc trái dưới")
	assert_string_contains(hints.get_place_hint_text(), InteractPrompt.action_key_text(&"use_tool"))
	assert_eq(placer.get_anchor(), sand, "Ô trước mặt")
	assert_true(placer.get_check().ok)
	assert_true(placer.try_place())
	assert_eq(Inventory.get_slot_qty(3), 1, "Trừ 1 bếp")
	assert_eq(Structures.get_at(sand), 1)
	assert_false(placer.get_check().ok, "Ô vừa đặt thành đỏ")
	assert_false(placer.try_place(), "Không đặt chồng")
	assert_eq(Inventory.get_slot_qty(3), 1, "Không đặt được thì không trừ")
	placer.cancel()
	assert_false(placer.is_active(), "Esc thoát chế độ đặt")
	assert_false(hints.is_place_hint_shown())
	assert_true(placer.resume(), "Bấm chuột trái lần nữa thì vào lại")
	Inventory.select_hotbar(0)
	assert_false(placer.is_active(), "Đổi ô hotbar thì thoát")


func test_translation_keys_exist() -> void:
	var keys: Array[String] = [
		"KEYHINT_PLACE",
		"PROMPT_HOLD_DISMANTLE",
		"CAMPFIRE_LIGHT",
		"CAMPFIRE_FEED",
		"CAMPFIRE_BURNING",
		"NOTICE_FIRE_FULL",
		"NOTICE_NEED_TWIGS",
		"DISMANTLE_CONFIRM_FIRE",
		"ACTION_SLEEP",
		"NOTICE_NOT_SLEEPY",
	]
	for key: String in PlaceCheck.REASON_KEYS.values():
		if not key.is_empty():
			keys.append(key)
	for key: String in keys:
		assert_ne(tr(key), key, "Có key dịch %s" % key)


func test_sound_ids_are_registered() -> void:
	for id: StringName in [
		&"place_structure",
		&"place_denied",
		&"fire_ignite",
		&"fire_out",
		&"fire_crackle",
		&"campfire_feed",
		&"tent_rustle",
		&"dismantle_structure",
	]:
		assert_true(AudioManager.table.has_id(id), "Có id âm thanh %s" % id)


func test_audio_loop_only_plays_near_listener() -> void:
	var table: SfxTable = SfxTable.new()
	table.sounds[&"test_loop"] = AudioStreamWAV.new()
	var original: SfxTable = AudioManager.table
	AudioManager.table = table
	var handle: int = AudioManager.start_loop(&"test_loop", Vector2(1000.0, 0.0), 300.0)
	assert_true(AudioManager.has_loop(handle))
	AudioManager.update_loops(Vector2.ZERO)
	assert_eq(AudioManager.get_playing_loop_count(), 0, "Xa quá thì không phát")
	AudioManager.update_loops(Vector2(800.0, 0.0))
	assert_eq(AudioManager.get_playing_loop_count(), 1, "Lại gần thì phát")
	AudioManager.stop_loop(handle)
	assert_false(AudioManager.has_loop(handle))
	assert_eq(AudioManager.get_playing_loop_count(), 0)
	AudioManager.table = original
