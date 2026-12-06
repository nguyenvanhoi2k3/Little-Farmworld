class_name Campfire
extends StructureNode
## Bếp lửa: vòng đá + củi chéo, lửa bằng hạt, đốm tàn bay lên, ánh sáng cam chập chờn
## (sáng rõ khi trời tối). Nhiên liệu nằm trong state ở Structures (CampfireData), hết thì tắt dần,
## còn tro và khói mỏng. Tương tác: nhóm lại hoặc thêm củi (tốn fuel_cost cành khô).
## Là trạm chế tạo "campfire" khi đang cháy.
## _process chỉ chạy khi có lửa (hoặc ánh sáng đang tắt dần) và đang ở trên màn hình.

enum FeedResult {
	LIT,
	FED,
	FULL,
	NO_FUEL,
	INVALID,
}

const STATION_ID: StringName = &"campfire"

@export_group("Light")
## Độ sáng ban ngày (gần như không thấy).
@export var day_energy: float = 0.06
## Độ sáng lúc tối hẳn.
@export var night_energy: float = 1.1
## Biên độ chập chờn (0.12 = ±12%).
@export_range(0.0, 0.5, 0.01) var flicker_amount: float = 0.12
## Tốc độ sóng chập chờn (1 = chậm vừa).
@export var flicker_speed: float = 1.0
## Thời gian ánh sáng bừng lên khi nhóm (giây).
@export var light_rise_duration: float = 0.6
## Thời gian ánh sáng mờ đi khi tắt (giây).
@export var light_fade_duration: float = 1.8

@export_group("Smoke")
## Khói mỏng bay bao lâu sau khi tắt (giây).
@export var smoke_duration: float = 10.0

@export_group("Sound")
## Người chơi trong khoảng này (pixel) thì nghe tiếng lửa tí tách.
@export var crackle_distance: float = 448.0

var _burning: bool = false
var _can_feed: bool = true
var _state_applied: bool = false
var _time: float = 0.0
var _light_strength: float = 0.0
var _light_tween: Tween
var _smoke_tween: Tween
var _loop_handle: int = 0
var _day_night: DayNightModulate
var _prompt_light: Dictionary = {}
var _prompt_feed: Dictionary = {}
var _prompt_full: Dictionary = {}

@onready var _flame: CPUParticles2D = $Flame
@onready var _embers: CPUParticles2D = $Embers
@onready var _smoke: CPUParticles2D = $Smoke
@onready var _light: PointLight2D = $Light
@onready var _logs: StructurePlaceholder = $Visual/Logs
@onready var _ash: Node2D = $Visual/Ash


func _ready() -> void:
	_day_night = get_tree().get_first_node_in_group(DayNightModulate.GROUP) as DayNightModulate
	_time = float(absi(uid * 7919) % 1000) * 0.01
	_prompt_light = _make_prompt(&"interact", _with_dismantle_hint(tr("CAMPFIRE_LIGHT")), true)
	_prompt_feed = _make_prompt(&"interact", _with_dismantle_hint(tr("CAMPFIRE_FEED")), true)
	_prompt_full = _make_prompt(&"interact", _with_dismantle_hint(tr("CAMPFIRE_BURNING")), true)
	super._ready()
	_update_processing()


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	var wave: float = sin(_time * 1.9) * 0.6 + sin(_time * 4.7 + 1.3) * 0.4
	var base: float = lerpf(day_energy, night_energy, _darkness())
	_light.energy = base * _light_strength * (1.0 + flicker_amount * wave)


func _exit_tree() -> void:
	_stop_crackle()


func get_station_id() -> StringName:
	return STATION_ID


func is_station_active() -> bool:
	return not is_preview and is_burning()


func is_burning() -> bool:
	var campfire: CampfireData = get_campfire_data()
	return campfire != null and Structures.has_structure(uid) and campfire.is_burning(Structures.get_state(uid))


func get_campfire_data() -> CampfireData:
	return data as CampfireData


## Số phút game còn cháy.
func get_fuel() -> float:
	var campfire: CampfireData = get_campfire_data()
	return campfire.get_fuel(Structures.get_state(uid)) if campfire != null else 0.0


## Nhóm lửa (đang tắt) hoặc thêm củi (đang cháy): trừ fuel_cost món fuel_item rồi cập nhật state.
## Thiếu củi hoặc đã đầy thì không trừ gì.
func try_feed() -> FeedResult:
	var campfire: CampfireData = get_campfire_data()
	if campfire == null or campfire.fuel_item == null or not Structures.has_structure(uid):
		return FeedResult.INVALID
	var state: Dictionary = Structures.get_state(uid)
	var was_burning: bool = campfire.is_burning(state)
	if not campfire.can_feed(state):
		return FeedResult.FULL
	if not Inventory.remove(campfire.fuel_item, campfire.fuel_cost):
		return FeedResult.NO_FUEL
	campfire.feed(state)
	Structures.set_state(uid, state)
	if not was_burning:
		return FeedResult.LIT
	AudioManager.play_sfx(&"campfire_feed", global_position)
	return FeedResult.FED


## Player gọi mỗi khung khi đang nhìn bếp: chỉ đọc giá trị đã lưu sẵn, không chép state.
func get_interact_prompt(_held_item: ItemData) -> Dictionary:
	if not _burning:
		return _prompt_light
	return _prompt_feed if _can_feed else _prompt_full


func interact(player: Player) -> void:
	match try_feed():
		FeedResult.FULL:
			player.show_notice(tr("NOTICE_FIRE_FULL"))
		FeedResult.NO_FUEL:
			var campfire: CampfireData = get_campfire_data()
			player.show_notice(tr("NOTICE_NEED_TWIGS").format({"count": campfire.fuel_cost}))


func needs_dismantle_confirm() -> bool:
	return _burning


func get_dismantle_confirm_key() -> String:
	return "DISMANTLE_CONFIRM_FIRE"


func before_dismantle() -> void:
	if _burning:
		AudioManager.play_sfx(&"fire_out", global_position)
	_stop_crackle()


func _apply_state(state: Dictionary, animate: bool) -> void:
	var campfire: CampfireData = get_campfire_data()
	var burning: bool = campfire != null and campfire.is_burning(state)
	_can_feed = campfire != null and campfire.can_feed(state)
	if _state_applied and burning == _burning:
		return
	_state_applied = true
	_burning = burning
	if burning:
		_show_lit(animate)
	else:
		_show_out(animate)
	_update_crackle()
	_update_processing()


func _enter_preview() -> void:
	super._enter_preview()
	_flame.emitting = false
	_embers.emitting = false
	_smoke.emitting = false
	_light.enabled = false
	_ash.visible = false


func _on_screen_changed(_visible: bool) -> void:
	_update_processing()


func _show_lit(animate: bool) -> void:
	_kill_tween(_smoke_tween)
	_flame.emitting = true
	_embers.emitting = true
	_smoke.emitting = false
	_ash.visible = false
	_logs.charred = false
	_light.enabled = true
	_kill_tween(_light_tween)
	if not animate:
		_light_strength = 1.0
		return
	AudioManager.play_sfx(&"fire_ignite", global_position)
	_light_tween = create_tween()
	_light_tween.tween_property(self, "_light_strength", 1.0, light_rise_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _show_out(animate: bool) -> void:
	_flame.emitting = false
	_embers.emitting = false
	_ash.visible = true
	_logs.charred = true
	_kill_tween(_light_tween)
	_kill_tween(_smoke_tween)
	if not animate:
		_light_strength = 0.0
		_light.energy = 0.0
		_light.enabled = false
		_smoke.emitting = false
		return
	AudioManager.play_sfx(&"fire_out", global_position)
	_light_tween = create_tween()
	_light_tween.tween_property(self, "_light_strength", 0.0, light_fade_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_light_tween.tween_callback(_on_light_faded)
	_smoke.emitting = true
	_smoke_tween = create_tween()
	_smoke_tween.tween_interval(smoke_duration)
	_smoke_tween.tween_callback(_stop_smoke)


func _on_light_faded() -> void:
	_light.energy = 0.0
	_light.enabled = false
	_update_processing()


func _stop_smoke() -> void:
	_smoke.emitting = false


func _update_processing() -> void:
	var lit: bool = _burning or _light_strength > 0.0
	set_process(not is_preview and lit and _on_screen)


## Tiếng lửa tí tách lặp lại khi đang cháy; AudioManager tự bật/tắt theo khoảng cách người nghe.
func _update_crackle() -> void:
	if _burning and not is_preview and is_inside_tree():
		if _loop_handle == 0:
			_loop_handle = AudioManager.start_loop(&"fire_crackle", global_position, crackle_distance)
	else:
		_stop_crackle()


func _stop_crackle() -> void:
	if _loop_handle != 0:
		AudioManager.stop_loop(_loop_handle)
		_loop_handle = 0


## Độ tối của ngày đêm (0 ban ngày, 1 tối hẳn).
func _darkness() -> float:
	if _day_night == null or not is_instance_valid(_day_night):
		return 0.0
	return _day_night.get_darkness()


func _kill_tween(tween: Tween) -> void:
	if tween != null:
		tween.kill()
