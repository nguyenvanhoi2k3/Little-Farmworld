class_name ResourceNode
extends Node2D
## Một tài nguyên hái lượm trên bản đồ. Hình, va chạm và luật hái đọc từ ResourceNodeData,
## nên thêm loại mới chỉ cần thêm file .tres. Gốc node là chân vật (y-sort theo gốc).

enum HitResult {
	HIT,
	HARVESTED,
	WRONG_TOOL,
	UNAVAILABLE,
	TOO_TIRED,
}

## Trạng thái (hits_left, harvested, days_since_harvest) vừa đổi.
signal state_changed(node: ResourceNode)
## Hái xong: drops là danh sách { "item": ItemData, "qty": int } đã rơi ra.
signal harvest_completed(drops: Array[Dictionary])

const FLASH_SHADER: Shader = preload("res://scenes/objects/resource_node.gdshader")
const KEY_HITS_LEFT: String = "hits_left"
const KEY_HARVESTED: String = "harvested"
const KEY_DAYS: String = "days_since_harvest"
## Layer player | resource | structure: có vật đè lên thì chưa mọc lại.
const BLOCKER_MASK: int = 2 | 4 | 8

@export var data: ResourceNodeData
## Tắt để test: không sinh Pickup thật khi hái xong.
@export var spawn_pickups: bool = true

@export_group("Hit")
@export var shake_duration: float = 0.12
## Biên độ rung lắc ngang khi trúng (pixel).
@export var shake_strength: float = 4.0
@export_range(1, 10, 1) var debris_min: int = 3
@export_range(1, 10, 1) var debris_max: int = 5

@export_group("Harvest")
## Thời gian xẹp xuống của bụi/ốc/cành (giây).
@export var squash_duration: float = 0.12
## Thời gian đổ nghiêng của tre/cọ (giây).
@export var topple_duration: float = 0.45
@export_range(30.0, 90.0, 1.0) var topple_degrees: float = 82.0
@export var fade_duration: float = 0.35
## Rung màn hình khi tre/cọ đổ (pixel, giây).
@export var fall_shake_strength: float = 2.5
@export var fall_shake_duration: float = 0.1
## Độ lệch hướng văng của đồ rơi (radian).
@export_range(0.0, 1.5, 0.05) var drop_spread: float = 0.7

@export_group("Regrow")
@export var regrow_duration: float = 0.45
@export_range(0.3, 1.0, 0.05) var regrow_start_scale: float = 0.7

@export_group("Sway")
## Thời gian một nhịp đung đưa (giây).
@export var sway_period: float = 3.2

var node_id: StringName = &""
var hits_left: int = 0
var harvested: bool = false
var days_since_harvest: int = 0

var _full_visual: Node2D
var _depleted_visual: Node2D
var _material: ShaderMaterial
var _sway_phase: float = 0.0
var _sway_time: float = 0.0
var _flash_frame: int = -1
var _effect_tween: Tween
var _shake_tween: Tween
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _visual: Node2D = $Visual
@onready var _body: StaticBody2D = $Body
@onready var _body_shape: CollisionShape2D = $Body/CollisionShape2D
@onready var _interact_area: Area2D = $InteractArea
@onready var _interact_shape: CollisionShape2D = $InteractArea/CollisionShape2D
@onready var _debris: CPUParticles2D = $Debris


## Gán data và id trước khi đưa vào cây scene.
func setup(new_data: ResourceNodeData, new_id: StringName) -> void:
	data = new_data
	node_id = new_id


func _ready() -> void:
	if data == null:
		push_error("ResourceNode '%s' chưa có data" % name)
		set_process(false)
		return
	if node_id == &"":
		node_id = StringName(name)
	hits_left = data.hits_to_harvest
	_rng.randomize()
	_sway_phase = float(absi(hash(node_id)) % 1000) / 1000.0 * TAU
	_material = ShaderMaterial.new()
	_material.shader = FLASH_SHADER
	_visual.material = _material
	_build_shapes()
	_build_visuals()
	_apply_state()
	GameClock.day_started.connect(_on_day_started)


func _process(delta: float) -> void:
	if _flash_frame >= 0 and Engine.get_process_frames() - _flash_frame >= 2:
		_flash_frame = -1
		_material.set_shader_parameter(&"flash", 0.0)
	if data == null or data.sway_degrees <= 0.0 or harvested or sway_period <= 0.0:
		return
	_sway_time += delta
	var wave: float = sin(_sway_time / sway_period * TAU + _sway_phase)
	_visual.skew = deg_to_rad(data.sway_degrees) * wave


## Còn hái được không (Player chỉ làm nổi và nhắm vào vật còn hái được).
func is_interactable() -> bool:
	return data != null and not harvested


## Còn chiếm chỗ trên mặt đất không (chưa hái, hoặc đã hái nhưng còn gốc như bụi trụi, bãi sỏi).
## Công trình không được đặt đè lên vật còn chiếm chỗ.
func occupies_ground() -> bool:
	return data != null and (not harvested or data.depleted_visual_scene != null)


## Nội dung nhãn gợi ý khi người chơi đang cầm held_item (xem InteractPrompt.show_prompt).
## Tay không dùng E; công cụ dùng use_tool; thiếu công cụ thì báo "Cần …" và available = false.
func get_interact_prompt(held_item: ItemData) -> Dictionary:
	var required: ResourceNodeData.Tool = data.required_tool
	if required == ResourceNodeData.Tool.HAND:
		return _make_prompt(&"interact", data.action_verb, true)
	if ResourceNodeData.tool_for_item(held_item) == required:
		return _make_prompt(&"use_tool", data.action_verb, true)
	return _make_prompt(&"", "Cần %s" % ResourceNodeData.tool_display_name(required), false)


## Vị trí đáy nhãn gợi ý (tọa độ thế giới), ngay trên đỉnh hình.
func get_prompt_position() -> Vector2:
	return global_position + Vector2(0.0, -data.prompt_height)


func set_highlighted(enabled: bool) -> void:
	if _material != null:
		_material.set_shader_parameter(&"highlight", 1.0 if enabled else 0.0)


## Đánh một lần bằng tool. from_position: vị trí người đánh (để văng đồ và đổ ngược phía).
## Sai công cụ hoặc không đủ thể lực (TOO_TIRED) thì không trừ hits_left, không tốn thể lực.
## Thể lực được kiểm tra ngay tại đây, cùng chỗ phát stamina_spent, để không đường nào
## đánh được mà bỏ qua bước kiểm tra.
func try_hit(tool: ResourceNodeData.Tool, from_position: Vector2) -> HitResult:
	if not is_interactable():
		return HitResult.UNAVAILABLE
	if tool != data.required_tool:
		return HitResult.WRONG_TOOL
	if not PlayerStats.can_spend(data.stamina_cost):
		return HitResult.TOO_TIRED
	hits_left = maxi(hits_left - 1, 0)
	EventBus.stamina_spent.emit(data.stamina_cost)
	AudioManager.play_sfx(data.hit_sfx, global_position)
	_play_hit_effect(from_position)
	if hits_left > 0:
		state_changed.emit(self)
		return HitResult.HIT
	_harvest(from_position)
	return HitResult.HARVESTED


## Bốc thăm đồ rơi theo data.drops. Trả về [{ "item": ItemData, "qty": int }].
func roll_drops(rng: RandomNumberGenerator) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: DropEntry in data.drops:
		if entry == null:
			continue
		var qty: int = entry.roll(rng)
		if qty > 0:
			result.append({
				"item": entry.item,
				"qty": qty,
			})
	return result


## Qua một ngày: tăng days_since_harvest, đủ regrow_days thì mọc lại
## (trừ khi có vật đè lên chỗ đó, khi ấy thử lại hôm sau).
func advance_day() -> void:
	if not harvested or not data.regrows():
		return
	days_since_harvest += 1
	if days_since_harvest >= data.regrow_days and not is_spot_blocked():
		regrow(true)
		return
	state_changed.emit(self)


func regrow(animate: bool) -> void:
	harvested = false
	hits_left = data.hits_to_harvest
	days_since_harvest = 0
	_apply_state()
	state_changed.emit(self)
	if not animate:
		return
	_visual.scale = Vector2.ONE * regrow_start_scale
	_effect_tween = create_tween()
	_effect_tween.tween_property(_visual, "scale", Vector2.ONE, regrow_duration)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Có nhân vật hoặc vật khác (layer player, resource, structure) đang đè lên gốc không.
func is_spot_blocked() -> bool:
	if not is_inside_tree():
		return false
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = data.collision_radius
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = BLOCKER_MASK
	query.exclude = [_body.get_rid()]
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 1)
	return not hits.is_empty()


func to_dict() -> Dictionary:
	return {
		KEY_HITS_LEFT: hits_left,
		KEY_HARVESTED: harvested,
		KEY_DAYS: days_since_harvest,
	}


func from_dict(state: Dictionary) -> void:
	harvested = bool(state.get(KEY_HARVESTED, false))
	days_since_harvest = maxi(int(state.get(KEY_DAYS, 0)), 0)
	hits_left = clampi(int(state.get(KEY_HITS_LEFT, data.hits_to_harvest)), 0, data.hits_to_harvest)
	if harvested:
		hits_left = 0
	elif hits_left <= 0:
		hits_left = data.hits_to_harvest
	if is_node_ready():
		_apply_state()
	state_changed.emit(self)


func _make_prompt(action: StringName, text: String, available: bool) -> Dictionary:
	return {
		InteractPrompt.KEY_ACTION: action,
		InteractPrompt.KEY_TEXT: text,
		InteractPrompt.KEY_AVAILABLE: available,
	}


func _on_day_started(_day: int) -> void:
	advance_day()


func _harvest(from_position: Vector2) -> void:
	harvested = true
	days_since_harvest = 0
	var drops: Array[Dictionary] = roll_drops(_rng)
	if spawn_pickups:
		_spawn_drop_pickups(drops, from_position)
	_update_collisions()
	_play_harvest_effect(from_position)
	harvest_completed.emit(drops)
	state_changed.emit(self)


func _spawn_drop_pickups(drops: Array[Dictionary], from_position: Vector2) -> void:
	var away: Vector2 = from_position.direction_to(global_position)
	if away.is_zero_approx():
		away = Vector2.DOWN
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	for drop: Dictionary in drops:
		var item: ItemData = drop["item"]
		for i: int in int(drop["qty"]):
			var direction: Vector2 = away.rotated(_rng.randf_range(-drop_spread, drop_spread))
			Pickup.spawn(item, 1, origin, direction * _rng.randf_range(0.45, 0.85))


func _build_shapes() -> void:
	var body_circle: CircleShape2D = CircleShape2D.new()
	body_circle.radius = data.collision_radius
	_body_shape.shape = body_circle
	var interact_circle: CircleShape2D = CircleShape2D.new()
	interact_circle.radius = data.interact_radius
	_interact_shape.shape = interact_circle
	_interact_shape.position = Vector2(0.0, -data.hit_height * 0.5)
	_debris.position = Vector2(0.0, -data.hit_height)


func _build_visuals() -> void:
	_full_visual = _instantiate_visual(data.visual_scene)
	_depleted_visual = _instantiate_visual(data.depleted_visual_scene)


func _instantiate_visual(scene: PackedScene) -> Node2D:
	if scene == null:
		return null
	var visual: Node2D = scene.instantiate() as Node2D
	if visual == null:
		push_error("Hình của '%s' phải là Node2D" % data.id)
		return null
	_visual.add_child(visual)
	_use_parent_material(visual)
	return visual


func _use_parent_material(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).use_parent_material = true
	for child: Node in node.get_children():
		_use_parent_material(child)


## Đặt hình và va chạm theo trạng thái hiện tại, không hiệu ứng.
func _apply_state() -> void:
	if _effect_tween != null:
		_effect_tween.kill()
	_visual.position = Vector2.ZERO
	_visual.rotation = 0.0
	_visual.skew = 0.0
	_visual.scale = Vector2.ONE
	_visual.modulate = Color.WHITE
	if _full_visual != null:
		_full_visual.visible = not harvested
	if _depleted_visual != null:
		_depleted_visual.visible = harvested
	_visual.visible = not harvested or _depleted_visual != null
	_update_collisions()


func _update_collisions() -> void:
	var still_standing: bool = not harvested or _depleted_visual != null
	_body_shape.set_deferred(&"disabled", not (data.blocks_movement and still_standing))
	_interact_area.set_deferred(&"monitorable", not harvested)
	if harvested:
		set_highlighted(false)


func _play_hit_effect(from_position: Vector2) -> void:
	_material.set_shader_parameter(&"flash", 1.0)
	_flash_frame = Engine.get_process_frames()
	if _shake_tween != null:
		_shake_tween.kill()
	var step: float = shake_duration / 4.0
	_shake_tween = create_tween()
	_shake_tween.tween_property(_visual, "position:x", shake_strength, step)
	_shake_tween.tween_property(_visual, "position:x", -shake_strength, step)
	_shake_tween.tween_property(_visual, "position:x", shake_strength * 0.5, step)
	_shake_tween.tween_property(_visual, "position:x", 0.0, step)
	var away: Vector2 = from_position.direction_to(global_position + _debris.position)
	if away.is_zero_approx():
		away = Vector2.UP
	_debris.color = data.debris_color
	_debris.direction = (away + Vector2.UP * 0.6).normalized()
	_debris.amount = _rng.randi_range(debris_min, maxi(debris_min, debris_max))
	_debris.restart()


func _play_harvest_effect(from_position: Vector2) -> void:
	if _effect_tween != null:
		_effect_tween.kill()
	_visual.skew = 0.0
	_effect_tween = create_tween()
	if data.topples:
		var side: float = signf(global_position.x - from_position.x)
		if is_zero_approx(side):
			side = 1.0
		_effect_tween.tween_interval(shake_duration)
		_effect_tween.tween_property(_visual, "rotation", deg_to_rad(topple_degrees) * side, topple_duration)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_effect_tween.tween_callback(_on_topple_landed)
		_effect_tween.tween_property(_visual, "modulate:a", 0.0, fade_duration)
		_effect_tween.tween_callback(_apply_state)
		return
	AudioManager.play_sfx(data.harvest_sfx, global_position)
	_effect_tween.tween_property(_visual, "scale", Vector2(1.15, 0.78), squash_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _depleted_visual != null:
		_effect_tween.tween_callback(_swap_to_depleted)
		_effect_tween.tween_property(_visual, "scale", Vector2.ONE, squash_duration * 2.0)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	_effect_tween.tween_property(_visual, "modulate:a", 0.0, fade_duration)
	_effect_tween.tween_callback(_apply_state)


## Tre/cọ đổ chạm đất: rung màn hình và phát tiếng đổ.
func _on_topple_landed() -> void:
	EventBus.screen_shake_requested.emit(fall_shake_strength, fall_shake_duration)
	AudioManager.play_sfx(data.harvest_sfx, global_position)


func _swap_to_depleted() -> void:
	if _full_visual != null:
		_full_visual.visible = false
	if _depleted_visual != null:
		_depleted_visual.visible = true
