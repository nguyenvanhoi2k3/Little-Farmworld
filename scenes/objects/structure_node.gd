class_name StructureNode
extends Node2D
## Gốc chung của công trình đặt trên bản đồ (bếp lửa, lều…). Trạng thái thật nằm trong autoload
## Structures (tra bằng uid); node chỉ hiển thị, nghe Structures.structure_state_changed và gọi hàm.
## Gốc node là tâm vùng công trình chiếm (y-sort theo gốc).
##
## Con có thể có (tìm theo tên): Visual (bắt buộc), Body, InteractArea, Dust, ScreenNotifier.
## Bản xem trước (setup_preview) tắt va chạm, không vào group trạm, không nghe trạng thái.
## Loại cụ thể kế thừa và viết lại get_interact_prompt, interact, _apply_state…

const HIGHLIGHT_SHADER: Shader = preload("res://scenes/objects/resource_node.gdshader")

## Độ cao nhãn gợi ý phím tính từ gốc (pixel), nên cao hơn đỉnh hình một chút.
@export var prompt_height: float = 64.0

@export_group("Place effect")
## Cỡ lúc mới "mọc" lên khi vừa đặt (rồi nảy về 1).
@export_range(0.3, 1.0, 0.05) var grow_start_scale: float = 0.8
@export var grow_duration: float = 0.4
## Thời gian thu nhỏ và mờ đi khi bị tháo (giây).
@export var remove_duration: float = 0.25

var uid: int = 0
var data: StructureData
var is_preview: bool = false

var _material: ShaderMaterial
var _effect_tween: Tween
var _on_screen: bool = false

@onready var _visual: Node2D = $Visual
@onready var _body: CollisionObject2D = get_node_or_null(^"Body") as CollisionObject2D
@onready var _interact_area: Area2D = get_node_or_null(^"InteractArea") as Area2D
@onready var _dust: CPUParticles2D = get_node_or_null(^"Dust") as CPUParticles2D
@onready var _screen_notifier: VisibleOnScreenNotifier2D = get_node_or_null(^"ScreenNotifier") as VisibleOnScreenNotifier2D


## Gán data và uid (công trình trong Structures) trước khi đưa vào cây scene.
func setup(new_data: StructureData, new_uid: int) -> void:
	data = new_data
	uid = new_uid


## Dùng làm hình xem trước mờ của chế độ đặt (không va chạm, không trạng thái).
func setup_preview(new_data: StructureData) -> void:
	data = new_data
	is_preview = true


func _ready() -> void:
	if is_preview:
		_enter_preview()
		return
	_material = ShaderMaterial.new()
	_material.shader = HIGHLIGHT_SHADER
	_visual.material = _material
	Structures.structure_state_changed.connect(_on_structure_state_changed)
	if _screen_notifier != null:
		_screen_notifier.screen_entered.connect(_set_on_screen.bind(true))
		_screen_notifier.screen_exited.connect(_set_on_screen.bind(false))
	_apply_state(Structures.get_state(uid), false)


## Nội dung nhãn gợi ý (xem InteractPrompt.show_prompt). Nên trả Dictionary dựng sẵn, không tạo mỗi khung.
func get_interact_prompt(_held_item: ItemData) -> Dictionary:
	return {}


## Bấm nhanh phím interact khi đứng trước công trình.
func interact(_player: Player) -> void:
	pass


## Tháo cần giữ thêm một lần nữa để xác nhận (bếp đang cháy).
func needs_dismantle_confirm() -> bool:
	return false


## Key dịch của chữ hỏi lại khi needs_dismantle_confirm().
func get_dismantle_confirm_key() -> String:
	return ""


## Gọi ngay trước khi tháo (dập lửa…).
func before_dismantle() -> void:
	pass


func get_prompt_position() -> Vector2:
	return global_position + Vector2(0.0, -prompt_height)


func set_highlighted(enabled: bool) -> void:
	if _material != null:
		_material.set_shader_parameter(&"highlight", 1.0 if enabled else 0.0)


func is_on_screen() -> bool:
	return _on_screen


## Vừa đặt xuống: "mọc" lên (cỡ grow_start_scale → 1, có nảy), bụi bay, tiếng đặt.
func play_place_effect() -> void:
	_kill_effect()
	_visual.scale = Vector2.ONE * grow_start_scale
	_effect_tween = create_tween()
	_effect_tween.tween_property(_visual, "scale", Vector2.ONE, grow_duration)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst_dust()
	AudioManager.play_sfx(&"place_structure", global_position)


## Bị tháo: tắt va chạm, thôi làm trạm, thu nhỏ và mờ đi rồi tự xóa.
func play_remove_effect() -> void:
	_kill_effect()
	remove_from_group(Crafting.STATION_GROUP)
	_disable_collisions()
	set_highlighted(false)
	_burst_dust()
	_effect_tween = create_tween().set_parallel(true)
	_effect_tween.tween_property(_visual, "scale", Vector2(1.1, 0.7), remove_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_effect_tween.tween_property(self, "modulate:a", 0.0, remove_duration)
	_effect_tween.chain().tween_callback(queue_free)


## Đặt hình theo state. animate = false khi vừa dựng node (vào cảnh, nạp game).
func _apply_state(_state: Dictionary, _animate: bool) -> void:
	pass


## Bản xem trước: tắt va chạm và mọi thứ chạy liên tục. Loại cụ thể tắt thêm hạt, ánh sáng…
func _enter_preview() -> void:
	remove_from_group(Crafting.STATION_GROUP)
	if _body != null:
		_body.collision_layer = 0
	if _interact_area != null:
		_interact_area.collision_layer = 0
	set_process(false)
	if _screen_notifier != null:
		_screen_notifier.queue_free()
		_screen_notifier = null


## Vào hoặc ra khỏi màn hình (theo ScreenNotifier).
func _on_screen_changed(_visible: bool) -> void:
	pass


func _make_prompt(action: StringName, text: String, available: bool) -> Dictionary:
	return {
		InteractPrompt.KEY_ACTION: action,
		InteractPrompt.KEY_TEXT: text,
		InteractPrompt.KEY_AVAILABLE: available,
	}


## Chữ nhãn kèm gợi ý giữ phím để tháo, ví dụ "Ngủ · giữ: tháo".
func _with_dismantle_hint(text: String) -> String:
	return tr("PROMPT_HOLD_DISMANTLE").format({"action": text})


func _on_structure_state_changed(changed_uid: int) -> void:
	if changed_uid == uid and Structures.has_structure(uid):
		_apply_state(Structures.get_state(uid), true)


func _set_on_screen(visible_now: bool) -> void:
	if visible_now == _on_screen:
		return
	_on_screen = visible_now
	_on_screen_changed(visible_now)


func _disable_collisions() -> void:
	if _body != null:
		_body.set_deferred(&"collision_layer", 0)
	if _interact_area != null:
		_interact_area.set_deferred(&"collision_layer", 0)


func _burst_dust() -> void:
	if _dust != null:
		_dust.restart()


func _kill_effect() -> void:
	if _effect_tween != null:
		_effect_tween.kill()
	_visual.scale = Vector2.ONE
	modulate.a = 1.0
