class_name Player
extends CharacterBody2D
## Nhân vật người chơi: di chuyển 8 hướng, hướng nhìn, vùng tương tác
## và các chuyển động "sống" (nhún, thở, nghiêng) của node Visual.

@export_group("Movement")
## Tốc độ tối đa (pixel/giây).
@export var max_speed: float = 220.0
## Gia tốc khi giữ phím (pixel/giây²). Càng lớn càng nhanh đạt tốc độ tối đa.
@export var acceleration: float = 2800.0
## Giảm tốc khi thả phím (pixel/giây²). Càng lớn càng dừng gấp.
@export var friction: float = 3200.0

@export_group("Facing")
## Tốc độ mũi chỉ hướng xoay theo hướng nhìn. Càng lớn càng xoay nhanh.
@export var turn_speed: float = 16.0

@export_group("Interaction")
## Khoảng cách từ tâm thân tới tâm vùng tương tác (pixel).
@export var interact_distance: float = 40.0
## Bao lâu dò nước trước mặt một lần (giây), để hiện nhãn "Uống".
@export var water_check_interval: float = 0.15
## Độ cao nhãn "Uống" so với tâm ô nước trước mặt (pixel).
@export var water_prompt_height: float = 28.0
## Cỡ ô bản đồ: nhãn "Uống" bám tâm ô nước nên không nhảy theo từng bước chân.
@export var water_tile_size: float = 64.0

@export_group("Feel")
## Quãng đường cho một nhịp nhún khi đi (pixel). Nhỏ hơn = nhún dồn dập hơn.
@export_range(8.0, 200.0, 1.0) var step_length: float = 56.0
## Biên độ nhún khi đi (0.035 = co giãn 3,5%).
@export_range(0.0, 0.1, 0.005) var walk_bob_amount: float = 0.035
## Biên độ thở khi đứng yên (0.015 = 1,5%).
@export_range(0.0, 0.05, 0.005) var breath_amount: float = 0.015
## Thời gian một nhịp thở (giây).
@export_range(0.5, 6.0, 0.1) var breath_period: float = 2.6
## Biên độ thở dốc khi kiệt sức (sâu hơn thở thường).
@export_range(0.0, 0.15, 0.005) var tired_breath_amount: float = 0.05
## Thời gian một nhịp thở dốc (giây, chậm hơn thở thường).
@export_range(0.5, 6.0, 0.1) var tired_breath_period: float = 3.2
## Tốc độ chuyển giữa thở thường và thở dốc. Càng lớn càng đổi gấp.
@export var breath_blend_speed: float = 3.0
## Góc nghiêng tối đa khi đổi hướng đột ngột (độ).
@export_range(0.0, 20.0, 0.5) var max_lean_degrees: float = 6.0
## Tốc độ nghiêng và trở về thẳng. Càng lớn càng nhanh.
@export var lean_response: float = 14.0

@export_group("Notice")
## Khoảng cách tối thiểu giữa hai lần hiện thông báo trên đầu (giây).
@export var notice_cooldown: float = 1.0
## Thời gian thông báo bay lên rồi mờ (giây).
@export var notice_duration: float = 1.0
## Độ cao thông báo so với chân nhân vật (pixel).
@export var notice_height: float = 72.0
@export var notice_color: Color = Color(1.0, 0.93, 0.8)

@export_group("Eat")
## Tổng thời gian hiệu ứng ăn: món hiện lên, vào miệng, nhai (giây).
@export var eat_duration: float = 0.6
## Độ cao món ăn hiện trên đầu (pixel).
@export var eat_icon_height: float = 84.0
@export var eat_text_color: Color = Color(0.6, 0.92, 0.5)

@export_group("Harvest")
## Thời gian chờ giữa hai lần hái/chém (giây).
@export var action_cooldown: float = 0.35
## Độ cúi khi hái tay (scale y của thân, 1 = không cúi).
@export_range(0.6, 1.0, 0.01) var pick_squash: float = 0.82
## Quãng lao về phía trước khi chém (pixel).
@export var slash_lunge: float = 10.0
## Góc xoay thân khi chém (độ).
@export_range(0.0, 45.0, 1.0) var slash_degrees: float = 18.0
## Tổng thời gian một động tác hái/chém (giây), nên ngắn hơn action_cooldown.
@export var action_duration: float = 0.25

@export_group("Structure")
## Giữ phím interact bao lâu thì tháo công trình (giây).
@export var dismantle_hold_time: float = 1.0
## Thả phím trước mốc này thì tính là bấm nhanh (nhóm lửa, ngủ…), giây. Sau mốc này mới hiện vòng tháo.
@export var tap_max_time: float = 0.25
## Sau lần hỏi lại (bếp đang cháy), giữ lần nữa trong khoảng này thì mới tháo (giây).
@export var dismantle_confirm_window: float = 4.0
## Độ lệch hướng văng của nguyên liệu hoàn lại khi tháo (radian).
@export_range(0.0, 3.2, 0.05) var refund_spread: float = 1.2

@export_group("Drink")
@export var drink_text_color: Color = Color(0.55, 0.8, 1.0)

@export_group("Hurt")
## Màu thân nhân vật lúc bị mất máu.
@export var hurt_color: Color = Color(1.0, 0.35, 0.3)
@export var hurt_flash_duration: float = 0.35

@export_group("Drop")
## Điểm thả đồ cách thân nhân vật theo hướng nhìn (pixel).
@export var drop_distance: float = 20.0
## Lực ném đồ khi vứt (0–1, nhân với Pickup.launch_speed).
@export_range(0.1, 1.0, 0.05) var drop_strength: float = 0.8

@export_group("Camera")
@export var camera_limit_left: int = -10000000
@export var camera_limit_top: int = -10000000
@export var camera_limit_right: int = 10000000
@export var camera_limit_bottom: int = 10000000

@export_group("Debug")
## Vẽ vùng tương tác và hướng nhìn để kiểm tra.
@export var show_debug: bool = false:
	set(value):
		show_debug = value
		queue_redraw()

var facing: Vector2 = Vector2.DOWN

var _step_phase: float = 0.0
var _breath_phase: float = 0.0
var _lean: float = 0.0
var _previous_velocity: Vector2 = Vector2.ZERO
var _last_notice_msec: int = -100000
var _chew_tween: Tween
var _action_tween: Tween
var _action_cooldown_left: float = 0.0
var _highlighted: Node2D
var _hold_target: StructureNode
var _hold_time: float = 0.0
var _confirm_uid: int = 0
var _confirm_until_msec: int = 0
var _body_base_position: Vector2 = Vector2.ZERO
var _shake_left: float = 0.0
var _shake_duration: float = 0.0
var _shake_strength: float = 0.0
var _speed_multiplier: float = 1.0
var _tired: bool = false
var _breath_amount_now: float = 0.0
var _breath_period_now: float = 1.0
var _can_sprint: bool = true
var _sprinting: bool = false
var _sprint_multiplier: float = 1.0
var _near_water: bool = false
var _has_ladle: bool = false
var _water_check_left: float = 0.0
var _water_anchor: Vector2 = Vector2.ZERO
var _water_query: PhysicsPointQueryParameters2D
var _drink_prompt: Dictionary = {}
var _need_ladle_prompt: Dictionary = {}
var _hurt_tween: Tween

@onready var _visual: Node2D = $Visual
@onready var _body: Node2D = $Visual/Body
@onready var _pointer: Node2D = $Visual/Pointer
@onready var _interact_zone: Area2D = $InteractZone
@onready var _interact_shape: CollisionShape2D = $InteractZone/CollisionShape2D
@onready var _camera: Camera2D = $Camera2D
@onready var _prompt: InteractPrompt = $InteractPrompt
@onready var _placer: StructurePlacer = $StructurePlacer
@onready var _hold_ring: HoldRing = $HoldRing


## Tính velocity mới từ velocity hiện tại và hướng input.
## Hàm thuần (không đọc trạng thái node) để test được.
static func compute_velocity(
	current: Vector2,
	input_direction: Vector2,
	speed: float,
	accel: float,
	decel: float,
	delta: float
) -> Vector2:
	var direction: Vector2 = input_direction.limit_length(1.0)
	if direction.is_zero_approx():
		return current.move_toward(Vector2.ZERO, decel * delta)
	return current.move_toward(direction * speed, accel * delta)


const WATER_COLLISION_MASK: int = 16
const LADLE_ID: StringName = &"coconut_ladle"


## Trả về node gần origin nhất trong danh sách, hoặc null nếu danh sách rỗng.
static func pick_nearest(origin: Vector2, candidates: Array[Node2D]) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance: float = INF
	for candidate: Node2D in candidates:
		var distance: float = origin.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


func _ready() -> void:
	EventBus.item_consumed.connect(play_eat_effect)
	EventBus.screen_shake_requested.connect(start_screen_shake)
	Inventory.item_dropped.connect(throw_dropped_item)
	Inventory.inventory_changed.connect(_on_inventory_changed)
	PlayerStats.stats_changed.connect(_on_stats_changed)
	PlayerStats.status_changed.connect(_on_status_changed)
	PlayerStats.got_sick.connect(_on_got_sick)
	PlayerStats.damaged.connect(_on_damaged)
	Crafting.set_crafter(self)
	_breath_amount_now = breath_amount
	_breath_period_now = breath_period
	_sprint_multiplier = PlayerStats.balance.sprint_speed_multiplier
	_water_query = PhysicsPointQueryParameters2D.new()
	_water_query.collision_mask = WATER_COLLISION_MASK
	_drink_prompt = _make_prompt(&"interact", tr("ACTION_DRINK"), true)
	_need_ladle_prompt = _make_prompt(&"", tr("NOTICE_NEED_LADLE"), false)
	_refresh_from_stats()
	_on_inventory_changed()
	_body_base_position = _body.position
	_pointer.rotation = facing.angle()
	_update_interact_zone()
	_apply_camera_limits()


func _physics_process(delta: float) -> void:
	var input_direction: Vector2 = Vector2.ZERO
	if not is_menu_open():
		input_direction = Input.get_vector(
			&"move_left",
			&"move_right",
			&"move_up",
			&"move_down"
		)
	if not input_direction.is_zero_approx():
		facing = input_direction.normalized()
	_update_sprint(input_direction)

	velocity = compute_velocity(
		velocity,
		input_direction,
		get_current_max_speed(),
		acceleration,
		friction,
		delta
	)
	move_and_slide()

	_update_interact_zone()
	_update_visual(delta)
	_action_cooldown_left = maxf(_action_cooldown_left - delta, 0.0)
	_update_highlight()
	_update_hold(delta)
	_update_water_check(delta)
	_update_prompt()
	_update_screen_shake(delta)
	if show_debug:
		queue_redraw()


func _exit_tree() -> void:
	if Crafting.get_crafter() == self:
		Crafting.set_crafter(null)


func _unhandled_input(event: InputEvent) -> void:
	if is_menu_open():
		return
	if event.is_action_pressed(&"use_item"):
		var item: ItemData = Inventory.get_selected_item()
		if item != null and item.is_food():
			var mouse_anchor: Rect2 = Rect2(get_viewport().get_mouse_position(), Vector2.ZERO)
			EventBus.item_menu_requested.emit(Inventory.selected_hotbar_index, mouse_anchor)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact"):
		_on_interact_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_released(&"interact"):
		_on_interact_released()
	elif event.is_action_pressed(&"use_tool"):
		_use_held_tool()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"sprint") and not _can_sprint:
		_notice_cannot_sprint()


func _draw() -> void:
	if not show_debug or not is_node_ready():
		return
	var circle: CircleShape2D = _interact_shape.shape as CircleShape2D
	if circle == null:
		return
	var zone_center: Vector2 = _interact_zone.position
	draw_line(_body.position, zone_center, Color(1.0, 0.85, 0.2, 0.9), 2.0, true)
	draw_circle(zone_center, circle.radius, Color(1.0, 0.85, 0.2, 0.25), true, -1.0, true)
	draw_arc(zone_center, circle.radius, 0.0, TAU, 32, Color(1.0, 0.85, 0.2, 0.9), 2.0, true)


## Tốc độ tối đa lúc này: max_speed nhân hệ số của PlayerStats (chậm lại khi đói lả)
## và hệ số chạy nhanh khi đang giữ phím chạy.
## Đang mở túi đồ hoặc menu chế tạo: nhân vật đứng yên, không nhận phím thao tác.
func is_menu_open() -> bool:
	return Inventory.is_bag_open() or Crafting.is_menu_open()


func get_current_max_speed() -> float:
	var speed: float = max_speed * _speed_multiplier
	if _sprinting:
		speed *= _sprint_multiplier
	return speed


func is_sprinting() -> bool:
	return _sprinting


## Ô nước ngay trước mặt (vùng tương tác chạm lớp nước).
func is_facing_water() -> bool:
	if not is_inside_tree():
		return false
	_water_query.position = _interact_zone.global_position
	return not get_world_2d().direct_space_state.intersect_point(_water_query, 1).is_empty()


## Đang thở dốc vì kiệt sức (cho tới khi có lại thể lực).
func is_tired() -> bool:
	return _tired


## Vật gần nhất trong vùng tương tác (chỉ dò layer interact), hoặc null.
func get_interact_target() -> Node2D:
	var candidates: Array[Node2D] = []
	for body: Node2D in _interact_zone.get_overlapping_bodies():
		candidates.append(body)
	for area: Area2D in _interact_zone.get_overlapping_areas():
		candidates.append(area)
	return pick_nearest(_interact_zone.global_position, candidates)


## Vật để làm nổi và tương tác: tài nguyên còn hái được hoặc công trình, gần vùng tương tác nhất.
## Chạy mỗi khung nên không gom ứng viên vào mảng mới, chỉ giữ vật gần nhất.
func get_focus_target() -> Node2D:
	var origin: Vector2 = _interact_zone.global_position
	var nearest: Node2D = null
	var nearest_distance: float = INF
	for area: Area2D in _interact_zone.get_overlapping_areas():
		var candidate: Node2D = area.get_parent() as Node2D
		var resource: ResourceNode = candidate as ResourceNode
		if resource != null:
			if not resource.is_interactable():
				continue
		elif not candidate is StructureNode or candidate.is_queued_for_deletion():
			continue
		var distance: float = origin.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest


## Công trình đang được làm nổi (để tương tác hoặc tháo), hoặc null.
func get_structure_target() -> StructureNode:
	return _highlighted as StructureNode


func get_placer() -> StructurePlacer:
	return _placer


## Đang giữ phím interact trên công trình (vòng tiến độ tháo).
func get_hold_progress() -> float:
	if _hold_target == null or dismantle_hold_time <= 0.0:
		return 0.0
	return clampf(_hold_time / dismantle_hold_time, 0.0, 1.0)


## Tài nguyên còn hái được gần vùng tương tác nhất, hoặc null.
func get_harvest_target() -> ResourceNode:
	var candidates: Array[Node2D] = []
	for area: Area2D in _interact_zone.get_overlapping_areas():
		var node: ResourceNode = area.get_parent() as ResourceNode
		if node != null and node.is_interactable():
			candidates.append(node)
	return pick_nearest(_interact_zone.global_position, candidates) as ResourceNode


## Ném đồ vừa vứt khỏi túi ra trước mặt. Đồ không bị hút lại cho tới khi người chơi đi xa.
func throw_dropped_item(item: ItemData, qty: int) -> Pickup:
	if item == null or qty <= 0:
		return null
	var origin: Vector2 = global_position + facing * drop_distance
	var pickup: Pickup = Pickup.spawn(item, qty, origin, facing * drop_strength)
	pickup.require_player_to_leave()
	AudioManager.play_sfx(&"drop_item", origin)
	return pickup


## Rung camera nhẹ: strength pixel, giảm dần trong duration giây.
func start_screen_shake(strength: float, duration: float) -> void:
	if duration <= 0.0:
		return
	_shake_strength = strength
	_shake_duration = duration
	_shake_left = duration


func _on_interact_pressed() -> void:
	var structure: StructureNode = get_focus_target() as StructureNode
	if structure != null:
		_hold_target = structure
		_hold_time = 0.0
		return
	_harvest_by_hand()


## Thả phím interact: giữ chưa tới tap_max_time thì là bấm nhanh (tương tác với công trình).
func _on_interact_released() -> void:
	var target: StructureNode = _hold_target
	var held: float = _hold_time
	_cancel_hold()
	if target == null or not is_instance_valid(target) or is_menu_open():
		return
	if held <= tap_max_time:
		target.interact(self)


## Đếm thời gian giữ interact trên công trình; đủ dismantle_hold_time thì tháo.
func _update_hold(delta: float) -> void:
	if _hold_target == null:
		return
	if not is_instance_valid(_hold_target) or _hold_target != _highlighted or is_menu_open():
		_cancel_hold()
		return
	_hold_time += delta
	if _hold_time <= tap_max_time:
		return
	_hold_ring.show_progress(get_hold_progress(), _hold_target.get_prompt_position() + Vector2(0.0, -40.0))
	if _hold_time >= dismantle_hold_time:
		var target: StructureNode = _hold_target
		_cancel_hold()
		try_dismantle(target)


func _cancel_hold() -> void:
	_hold_target = null
	_hold_time = 0.0
	_hold_ring.hide_ring()


## Tháo công trình: bếp đang cháy thì lần đầu chỉ hỏi lại, giữ lần nữa (trong
## dismantle_confirm_window giây) mới dập lửa và tháo. Nguyên liệu hoàn lại rơi ra đất.
## Trả true nếu đã tháo.
func try_dismantle(target: StructureNode) -> bool:
	if target == null or not Structures.has_structure(target.uid):
		return false
	var now: int = Time.get_ticks_msec()
	if target.needs_dismantle_confirm():
		var confirmed: bool = _confirm_uid == target.uid and now <= _confirm_until_msec
		if not confirmed:
			_confirm_uid = target.uid
			_confirm_until_msec = now + int(dismantle_confirm_window * 1000.0)
			_last_notice_msec = -100000
			show_notice(tr(target.get_dismantle_confirm_key()))
			return false
	_confirm_uid = 0
	var origin: Vector2 = target.global_position
	target.before_dismantle()
	var refund: Array[Dictionary] = Structures.dismantle(target.uid)
	_spawn_refund(refund, origin)
	AudioManager.play_sfx(&"dismantle_structure", origin)
	return true


func _spawn_refund(refund: Array[Dictionary], origin: Vector2) -> void:
	var away: Vector2 = global_position.direction_to(origin)
	if away.is_zero_approx():
		away = Vector2.DOWN
	for entry: Dictionary in refund:
		var item: ItemData = entry[Inventory.KEY_ITEM]
		for i: int in int(entry[Inventory.KEY_QTY]):
			var direction: Vector2 = away.rotated(randf_range(-refund_spread, refund_spread))
			Pickup.spawn(item, 1, origin, direction * randf_range(0.4, 0.8))


func _harvest_by_hand() -> void:
	var target: ResourceNode = get_harvest_target()
	if target == null:
		if is_facing_water():
			_try_drink()
		return
	if target.data.required_tool != ResourceNodeData.Tool.HAND:
		_notice_need_tool(target.data.required_tool)
		return
	if _action_cooldown_left > 0.0:
		return
	_hit(target, ResourceNodeData.Tool.HAND)


func _use_held_tool() -> void:
	var held: ItemData = Inventory.get_selected_item()
	if held != null and held.is_placeable() and _placer.resume():
		return
	var tool: ResourceNodeData.Tool = ResourceNodeData.tool_for_item(Inventory.get_selected_item())
	var target: ResourceNode = get_harvest_target()
	if tool == ResourceNodeData.Tool.HAND:
		if target != null and target.data.required_tool != ResourceNodeData.Tool.HAND:
			_notice_need_tool(target.data.required_tool)
		return
	if _action_cooldown_left > 0.0:
		return
	if target == null or target.data.required_tool != tool:
		_action_cooldown_left = action_cooldown
		_play_slash(facing)
		return
	_hit(target, tool)


func _hit(target: ResourceNode, tool: ResourceNodeData.Tool) -> void:
	var result: ResourceNode.HitResult = target.try_hit(tool, global_position)
	if result == ResourceNode.HitResult.WRONG_TOOL:
		_notice_need_tool(target.data.required_tool)
		return
	if result == ResourceNode.HitResult.UNAVAILABLE:
		return
	if result == ResourceNode.HitResult.TOO_TIRED:
		show_notice(tr("NOTICE_TOO_TIRED"))
		PlayerStats.mark_exhausted()
		return
	_action_cooldown_left = action_cooldown
	if tool == ResourceNodeData.Tool.HAND:
		_play_pick()
	else:
		var direction: Vector2 = global_position.direction_to(target.global_position)
		_play_slash(facing if direction.is_zero_approx() else direction)


## Múc nước sông bằng gáo dừa: cần gáo trong túi.
func _try_drink() -> void:
	if not _has_ladle:
		show_notice(tr("NOTICE_NEED_LADLE"))
		return
	if _action_cooldown_left > 0.0:
		return
	if PlayerStats.thirst >= PlayerStats.MAX_VALUE:
		show_notice(tr("NOTICE_NOT_THIRSTY"))
		return
	var amount: float = PlayerStats.balance.drink_thirst_restore
	PlayerStats.drink(amount)
	_action_cooldown_left = action_cooldown
	_play_pick()
	AudioManager.play_sfx(&"drink_water", _interact_zone.global_position)
	_spawn_floating_text(tr("DRINK_RESTORE").format({"thirst": roundi(amount)}), drink_text_color, notice_height)


func _update_sprint(input_direction: Vector2) -> void:
	var wants_sprint: bool = not input_direction.is_zero_approx() and Input.is_action_pressed(&"sprint")
	var sprinting: bool = wants_sprint and _can_sprint
	if sprinting == _sprinting:
		return
	_sprinting = sprinting
	PlayerStats.set_sprinting(sprinting)
	if sprinting:
		AudioManager.play_sfx(&"sprint_start", global_position)


func _notice_cannot_sprint() -> void:
	if PlayerStats.is_thirsty():
		show_notice(tr("NOTICE_CANT_RUN_THIRSTY"))
	else:
		show_notice(tr("NOTICE_TOO_TIRED"))


func _refresh_from_stats() -> void:
	_speed_multiplier = PlayerStats.get_speed_multiplier()
	_can_sprint = PlayerStats.can_sprint()
	_tired = PlayerStats.is_exhausted()


func _on_stats_changed(_health: float, _hunger: float, _thirst: float, _stamina: float) -> void:
	_refresh_from_stats()


func _on_status_changed(_status: int, _active: bool) -> void:
	_refresh_from_stats()


func _on_inventory_changed() -> void:
	_has_ladle = Inventory.has(ItemDB.get_item(LADLE_ID))


## Mất máu: thân đỏ lên rồi trở lại, kêu đau.
func _on_damaged(_amount: float) -> void:
	AudioManager.play_sfx(&"player_hurt", global_position)
	if _hurt_tween != null:
		_hurt_tween.kill()
	_body.modulate = hurt_color
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(_body, "modulate", Color.WHITE, hurt_flash_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_got_sick() -> void:
	show_notice(tr("NOTICE_SICK"))


func _notice_need_tool(tool: ResourceNodeData.Tool) -> void:
	show_notice("Cần %s" % ResourceNodeData.tool_display_name(tool))


func _reset_body_pose() -> void:
	if _action_tween != null:
		_action_tween.kill()
	if _chew_tween != null:
		_chew_tween.kill()
	_body.position = _body_base_position
	_body.rotation = 0.0
	_body.scale = Vector2.ONE


## Hái tay: cúi nhẹ rồi đứng lên.
func _play_pick() -> void:
	_reset_body_pose()
	_action_tween = create_tween()
	_action_tween.tween_property(_body, "scale", Vector2(1.06, pick_squash), action_duration * 0.4)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(_body, "scale", Vector2.ONE, action_duration * 0.6)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Chém: lao nhẹ về phía direction và xoay thân, rồi về chỗ cũ.
func _play_slash(direction: Vector2) -> void:
	_reset_body_pose()
	AudioManager.play_sfx(&"swing_machete", global_position)
	var side: float = 1.0 if direction.x >= 0.0 else -1.0
	var lunge_position: Vector2 = _body_base_position + direction.normalized() * slash_lunge
	_action_tween = create_tween()
	_action_tween.tween_property(_body, "position", lunge_position, action_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.parallel().tween_property(_body, "rotation", deg_to_rad(slash_degrees) * side, action_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(_body, "position", _body_base_position, action_duration * 0.65)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_action_tween.parallel().tween_property(_body, "rotation", 0.0, action_duration * 0.65)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _update_highlight() -> void:
	var target: Node2D = get_focus_target()
	if target == _highlighted:
		return
	if is_instance_valid(_highlighted):
		_highlighted.call(&"set_highlighted", false)
	_highlighted = target
	if target != null:
		target.call(&"set_highlighted", true)


## Nhãn gợi ý phím trên vật đang được làm nổi; ẩn khi không có vật hoặc đang mở túi/menu chế tạo.
func _update_prompt() -> void:
	if is_menu_open():
		_prompt.hide_prompt()
		return
	if _highlighted == null:
		if _near_water:
			_prompt.show_prompt(_drink_prompt if _has_ladle else _need_ladle_prompt, _water_anchor)
		else:
			_prompt.hide_prompt()
		return
	var prompt: Dictionary = _highlighted.call(&"get_interact_prompt", Inventory.get_selected_item())
	_prompt.show_prompt(prompt, _highlighted.call(&"get_prompt_position"))


## Dò nước trước mặt theo nhịp water_check_interval (không dò mỗi khung).
func _update_water_check(delta: float) -> void:
	_water_check_left -= delta
	if _water_check_left > 0.0:
		return
	_water_check_left = water_check_interval
	_near_water = _highlighted == null and is_facing_water()
	if _near_water:
		var spot: Vector2 = _interact_zone.global_position
		if water_tile_size > 0.0:
			spot = (spot / water_tile_size).floor() * water_tile_size + Vector2.ONE * water_tile_size * 0.5
		_water_anchor = spot + Vector2(0.0, -water_prompt_height)


func _make_prompt(action: StringName, text: String, available: bool) -> Dictionary:
	return {
		InteractPrompt.KEY_ACTION: action,
		InteractPrompt.KEY_TEXT: text,
		InteractPrompt.KEY_AVAILABLE: available,
	}


func _update_screen_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	if _shake_left <= 0.0:
		_camera.offset = Vector2.ZERO
		return
	var falloff: float = _shake_left / _shake_duration
	_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_strength * falloff


## Hiện chữ ngắn trên đầu nhân vật, bay lên rồi mờ. Bỏ qua nếu vừa hiện chưa đủ notice_cooldown.
func show_notice(text: String) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_notice_msec < int(notice_cooldown * 1000.0):
		return false
	_last_notice_msec = now
	_spawn_floating_text(text, notice_color, notice_height)
	return true


## Hiệu ứng ăn: món ăn hiện trên đầu rồi thu nhỏ vào miệng, thân nhai nhóp nhép,
## chữ "+8 no, +5 thể lực" bay lên.
func play_eat_effect(item: ItemData, count: int = 1) -> void:
	if item == null:
		return
	var food: Sprite2D = Sprite2D.new()
	food.texture = item.icon
	food.z_index = 100
	food.position = Vector2(0.0, -eat_icon_height)
	food.scale = Vector2.ONE * 0.2
	add_child(food)
	var mouth: Vector2 = _body.position
	var food_tween: Tween = food.create_tween()
	food_tween.tween_property(food, "scale", Vector2.ONE * 0.65, eat_duration * 0.3)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	food_tween.tween_interval(eat_duration * 0.15)
	food_tween.tween_property(food, "position", mouth, eat_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	food_tween.parallel().tween_property(food, "scale", Vector2.ONE * 0.1, eat_duration * 0.35)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	food_tween.tween_callback(food.queue_free)
	food_tween.tween_callback(_chew)
	var text: String = item.get_food_text(count)
	if text.is_empty():
		text = "Ăn %s" % item.display_name
	_spawn_floating_text(text, eat_text_color, notice_height + 24.0)
	AudioManager.play_sfx(&"eat_food", global_position)


func _chew() -> void:
	if _chew_tween != null:
		_chew_tween.kill()
	_body.scale = Vector2.ONE
	_chew_tween = create_tween()
	var step: float = eat_duration * 0.12
	for i: int in 2:
		_chew_tween.tween_property(_body, "scale", Vector2(1.12, 0.9), step)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_chew_tween.tween_property(_body, "scale", Vector2.ONE, step)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _spawn_floating_text(text: String, color: Color, height: float) -> void:
	var label: Label = Label.new()
	label.text = text
	label.z_index = 100
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 20)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0.15, 0.1, 0.06))
	label.add_theme_constant_override(&"outline_size", 6)
	add_child(label)
	label.reset_size()
	label.position = Vector2(-label.size.x * 0.5, -height)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 28.0, notice_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, notice_duration * 0.5)\
		.set_delay(notice_duration * 0.5)
	tween.chain().tween_callback(label.queue_free)


## Đặt nhân vật tới vị trí mới ngay lập tức (không nội suy, camera không trượt theo).
func teleport(target: Vector2) -> void:
	global_position = target
	velocity = Vector2.ZERO
	_previous_velocity = Vector2.ZERO
	reset_physics_interpolation()
	if is_node_ready():
		_camera.reset_smoothing()


## Giới hạn camera trong một vùng thế giới (thường là kích thước bản đồ).
func set_camera_bounds(bounds: Rect2) -> void:
	camera_limit_left = floori(bounds.position.x)
	camera_limit_top = floori(bounds.position.y)
	camera_limit_right = ceili(bounds.end.x)
	camera_limit_bottom = ceili(bounds.end.y)
	if is_node_ready():
		_apply_camera_limits()
		_camera.reset_smoothing()


func _update_interact_zone() -> void:
	_interact_zone.position = _body.position + facing * interact_distance


func _update_visual(delta: float) -> void:
	var real_velocity: Vector2 = get_real_velocity()
	var speed: float = real_velocity.length()
	var speed_ratio: float = 0.0
	var current_max_speed: float = get_current_max_speed()
	if current_max_speed > 0.0:
		speed_ratio = clampf(speed / current_max_speed, 0.0, 1.0)

	var breath_blend: float = 1.0 - exp(-breath_blend_speed * delta)
	var target_amount: float = tired_breath_amount if _tired else breath_amount
	var target_period: float = tired_breath_period if _tired else breath_period
	_breath_amount_now = lerpf(_breath_amount_now, target_amount, breath_blend)
	_breath_period_now = maxf(lerpf(_breath_period_now, target_period, breath_blend), 0.1)

	_step_phase = fposmod(_step_phase + speed / step_length * delta, 1.0)
	_breath_phase = fposmod(_breath_phase + delta / _breath_period_now, 1.0)
	var walk_wave: float = sin(_step_phase * TAU) * walk_bob_amount
	var breath_wave: float = sin(_breath_phase * TAU) * _breath_amount_now
	var wave: float = lerpf(breath_wave, walk_wave, speed_ratio)
	_visual.scale = Vector2(1.0 - wave * 0.5, 1.0 + wave)

	var frame_acceleration: Vector2 = (real_velocity - _previous_velocity) / delta
	_previous_velocity = real_velocity
	var lean_ratio: float = 0.0
	if acceleration > 0.0:
		lean_ratio = clampf(frame_acceleration.x / acceleration, -1.0, 1.0)
	var target_lean: float = deg_to_rad(max_lean_degrees) * lean_ratio
	_lean = lerpf(_lean, target_lean, 1.0 - exp(-lean_response * delta))
	_visual.rotation = _lean

	_pointer.rotation = lerp_angle(
		_pointer.rotation,
		facing.angle(),
		1.0 - exp(-turn_speed * delta)
	)


func _apply_camera_limits() -> void:
	_camera.limit_left = camera_limit_left
	_camera.limit_top = camera_limit_top
	_camera.limit_right = camera_limit_right
	_camera.limit_bottom = camera_limit_bottom
