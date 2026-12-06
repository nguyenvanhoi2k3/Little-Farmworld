extends Node
## PlayerStats (autoload): Máu, No, Nước, Thể lực (đều 0–100) và các trạng thái của người chơi.
## Máu, No, Nước đổi theo GameClock.time_ticked (phút game). Thể lực tự hồi theo giây thật
## trong _process, chỉ bật khi đang hồi hoặc đang chạy nhanh.
## Ăn qua EventBus.item_consumed, tốn thể lực qua EventBus.stamina_spent.
## Số liệu cân bằng ở data/balance/survival_balance.tres.
## Các signal của hệ thống khai báo ngay tại đây (xem CLAUDE.md, mục Signal).

enum Status {
	HUNGRY,
	STARVING,
	THIRSTY,
	DEHYDRATED,
	EXHAUSTED,
	SICK,
	WOUNDED,
}

signal stats_changed(health: float, hunger: float, thirst: float, stamina: float)
## Một trạng thái (Đói, Khát, Kiệt sức…) vừa bắt đầu (active = true) hoặc vừa hết.
signal status_changed(status: Status, active: bool)
## Vừa bị đau bụng vì ăn đồ sống (phát cả khi đang đau bụng sẵn).
signal got_sick
## Vừa mất amount máu (đói lả, mất nước, sau này: thú dữ).
signal damaged(amount: float)
## Máu vừa về 0 (việc 1.9: ngất).
signal health_depleted

const MAX_VALUE: float = 100.0
const STATUS_COUNT: int = 7
## Thể lực được cập nhật theo từng bước này (giây) thay vì mỗi khung.
const STAMINA_STEP_SECONDS: float = 0.1
const EPSILON: float = 0.0001
const KEY_HEALTH: String = "health"
const KEY_HUNGER: String = "hunger"
const KEY_THIRST: String = "thirst"
const KEY_STAMINA: String = "stamina"
const KEY_EXHAUSTED: String = "exhausted"
const KEY_SICK_MINUTES: String = "sick_minutes_left"

@export var balance: SurvivalBalance = preload("res://data/balance/survival_balance.tres")

var health: float = MAX_VALUE
var hunger: float = MAX_VALUE
var thirst: float = MAX_VALUE
var stamina: float = MAX_VALUE

var _sick_minutes_left: float = 0.0
var _exhausted: bool = false
var _sprinting: bool = false
var _regen_wait: float = 0.0
var _step_time: float = 0.0
var _statuses: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	GameClock.time_ticked.connect(_on_time_ticked)
	EventBus.item_consumed.connect(eat)
	EventBus.stamina_spent.connect(_on_stamina_spent)
	_update_processing()


func _process(delta: float) -> void:
	if GameClock.is_paused():
		return
	_step_time += delta
	if _step_time < STAMINA_STEP_SECONDS:
		return
	var seconds: float = _step_time
	_step_time = 0.0
	update_stamina(seconds)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event.is_action_pressed(&"debug_stats_low"):
		debug_set_low()
		get_viewport().set_input_as_handled()


## status: một giá trị của Status.
func has_status(status: int) -> bool:
	return _statuses & (1 << status) != 0


## Danh sách trạng thái đang có (theo thứ tự trong enum Status).
func get_active_statuses() -> Array[Status]:
	var result: Array[Status] = []
	for bit: int in STATUS_COUNT:
		if _statuses & (1 << bit) != 0:
			result.append(bit as Status)
	return result


func is_hungry() -> bool:
	return hunger < balance.hungry_threshold


func is_starving() -> bool:
	return hunger <= 0.0


func is_thirsty() -> bool:
	return thirst < balance.thirsty_threshold


func is_dehydrated() -> bool:
	return thirst <= 0.0


func is_exhausted() -> bool:
	return _exhausted


func is_sick() -> bool:
	return _sick_minutes_left > 0.0


func is_sprinting() -> bool:
	return _sprinting


func get_sick_minutes_left() -> float:
	return _sick_minutes_left


## Hệ số nhân tốc độ đi: chậm lại khi đói lả.
func get_speed_multiplier() -> float:
	if is_starving():
		return balance.starving_speed_multiplier
	return 1.0


## Hệ số tốc độ hồi thể lực: chậm khi đói, khi đau bụng.
func get_stamina_regen_multiplier() -> float:
	var multiplier: float = 1.0
	if is_hungry():
		multiplier *= balance.hungry_stamina_regen_multiplier
	if is_sick():
		multiplier *= balance.sick_stamina_regen_multiplier
	return multiplier


## Chạy nhanh được không: không kiệt sức, còn thể lực, không khát.
func can_sprint() -> bool:
	return not _exhausted and stamina > 0.0 and not is_thirsty()


## Player báo đang giữ phím chạy và đang di chuyển. Không chạy được thì bị bỏ qua.
func set_sprinting(active: bool) -> void:
	var sprinting: bool = active and can_sprint()
	if sprinting == _sprinting:
		return
	_sprinting = sprinting
	_update_processing()


## Đủ thể lực để làm việc tốn cost không. Đang kiệt sức thì luôn không.
func can_spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	return not _exhausted and stamina + EPSILON >= cost


## Trừ cost thể lực. Không đủ thì không trừ, trả false.
func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if not can_spend(cost):
		return false
	_regen_wait = balance.stamina_regen_delay
	_apply(health, hunger, thirst, stamina - cost)
	return true


## Báo kiệt sức (vd. định chặt mà không đủ thể lực): phải hồi tới exhausted_recover_stamina.
func mark_exhausted() -> void:
	if _exhausted:
		return
	_exhausted = true
	_refresh_statuses()


## Thể lực sau seconds giây thật: chạy nhanh thì tốn, không thì tự hồi (sau stamina_regen_delay).
func update_stamina(seconds: float) -> void:
	if seconds <= 0.0:
		return
	if _sprinting:
		_regen_wait = balance.stamina_regen_delay
		_apply(health, hunger, thirst, stamina - balance.sprint_stamina_per_second * seconds)
		if not can_sprint():
			_sprinting = false
	else:
		var regen_seconds: float = maxf(seconds - _regen_wait, 0.0)
		_regen_wait = maxf(_regen_wait - seconds, 0.0)
		if regen_seconds > 0.0:
			var gain: float = balance.stamina_regen_per_second * get_stamina_regen_multiplier() * regen_seconds
			_apply(health, hunger, thirst, stamina + gain)
	_update_processing()


## Số món item cần ăn để no đầy (ít nhất 1).
func portions_to_fill(item: ItemData) -> int:
	if item == null or item.hunger_restore <= 0:
		return 1
	return maxi(ceili((MAX_VALUE - hunger) / float(item.hunger_restore)), 1)


## Ăn count món item cùng lúc: cộng no và thể lực.
## Đồ có sick_chance thì bốc thăm đau bụng cho từng món (đau bụng tối đa một lần).
func eat(item: ItemData, count: int = 1) -> void:
	if item == null or count <= 0:
		return
	var new_stamina: float = stamina + item.stamina_restore * count
	var sick: bool = false
	if item.sick_chance > 0.0:
		for i: int in count:
			if _rng.randf() < item.sick_chance:
				sick = true
				break
	if sick:
		new_stamina -= balance.sick_stamina_loss
		_sick_minutes_left = maxf(balance.sick_duration_minutes, 0.0)
	_apply(health, hunger + item.hunger_restore * count, thirst, new_stamina)
	if sick:
		got_sick.emit()


## Uống amount điểm nước (múc nước sông).
func drink(amount: float) -> void:
	_apply(health, hunger, thirst + maxf(amount, 0.0), stamina)


## Mất amount máu.
func take_damage(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	var lost: float = minf(amount, health)
	_apply(health - lost, hunger, thirst, stamina)
	damaged.emit(lost)


func heal(amount: float) -> void:
	_apply(health + maxf(amount, 0.0), hunger, thirst, stamina)


## Qua đêm (việc 1.9 gọi khi ngủ hoặc ngất): trừ no và nước, restore_full thì hồi đầy thể lực
## và hết kiệt sức. Hết đau bụng.
func apply_overnight(hunger_loss: float, thirst_loss: float, restore_full: bool) -> void:
	_sick_minutes_left = 0.0
	if restore_full:
		_exhausted = false
	_apply(
		health,
		hunger - maxf(hunger_loss, 0.0),
		thirst - maxf(thirst_loss, 0.0),
		MAX_VALUE if restore_full else stamina
	)


## Đặt thẳng giá trị (debug, test). Vẫn cập nhật trạng thái như khi chơi.
func set_values(new_health: float, new_hunger: float, new_thirst: float, new_stamina: float) -> void:
	_apply(new_health, new_hunger, new_thirst, new_stamina)


## Về trạng thái đầu game: mọi chỉ số đầy, không trạng thái nào.
func reset() -> void:
	_exhausted = false
	_sprinting = false
	_regen_wait = 0.0
	_sick_minutes_left = 0.0
	_apply(MAX_VALUE, MAX_VALUE, MAX_VALUE, MAX_VALUE)


## F4 (chỉ bản debug): máu 50, đói 20, khát 20, thể lực 10 để thử nhanh các trạng thái.
func debug_set_low() -> void:
	set_values(50.0, 20.0, 20.0, 10.0)


func to_dict() -> Dictionary:
	return {
		KEY_HEALTH: health,
		KEY_HUNGER: hunger,
		KEY_THIRST: thirst,
		KEY_STAMINA: stamina,
		KEY_EXHAUSTED: _exhausted,
		KEY_SICK_MINUTES: _sick_minutes_left,
	}


func from_dict(data: Dictionary) -> void:
	_exhausted = bool(data.get(KEY_EXHAUSTED, false))
	_sick_minutes_left = maxf(float(data.get(KEY_SICK_MINUTES, 0.0)), 0.0)
	_sprinting = false
	_regen_wait = 0.0
	health = clampf(float(data.get(KEY_HEALTH, MAX_VALUE)), 0.0, MAX_VALUE)
	hunger = clampf(float(data.get(KEY_HUNGER, MAX_VALUE)), 0.0, MAX_VALUE)
	thirst = clampf(float(data.get(KEY_THIRST, MAX_VALUE)), 0.0, MAX_VALUE)
	stamina = clampf(float(data.get(KEY_STAMINA, MAX_VALUE)), 0.0, MAX_VALUE)
	_refresh_statuses()
	stats_changed.emit(health, hunger, thirst, stamina)
	_update_processing()


## Gán giá trị mới (kẹp 0–100), cập nhật kiệt sức và trạng thái, rồi phát stats_changed nếu có đổi.
func _apply(new_health: float, new_hunger: float, new_thirst: float, new_stamina: float) -> void:
	var old_health: float = health
	var old_hunger: float = hunger
	var old_thirst: float = thirst
	var old_stamina: float = stamina
	health = clampf(new_health, 0.0, MAX_VALUE)
	hunger = clampf(new_hunger, 0.0, MAX_VALUE)
	thirst = clampf(new_thirst, 0.0, MAX_VALUE)
	stamina = clampf(new_stamina, 0.0, MAX_VALUE)
	if stamina <= 0.0 and old_stamina > 0.0:
		_exhausted = true
	elif _exhausted and stamina >= balance.exhausted_recover_stamina:
		_exhausted = false
	if _sprinting and not can_sprint():
		_sprinting = false
	_refresh_statuses()
	if health != old_health or hunger != old_hunger or thirst != old_thirst or stamina != old_stamina:
		stats_changed.emit(health, hunger, thirst, stamina)
	if health <= 0.0 and old_health > 0.0:
		health_depleted.emit()
	_update_processing()


func _compute_statuses() -> int:
	var mask: int = 0
	if is_starving():
		mask |= 1 << Status.STARVING
	elif is_hungry():
		mask |= 1 << Status.HUNGRY
	if is_dehydrated():
		mask |= 1 << Status.DEHYDRATED
	elif is_thirsty():
		mask |= 1 << Status.THIRSTY
	if _exhausted:
		mask |= 1 << Status.EXHAUSTED
	if is_sick():
		mask |= 1 << Status.SICK
	if health < balance.low_health_threshold:
		mask |= 1 << Status.WOUNDED
	return mask


func _refresh_statuses() -> void:
	var mask: int = _compute_statuses()
	var changed: int = mask ^ _statuses
	_statuses = mask
	if changed == 0:
		return
	for bit: int in STATUS_COUNT:
		if changed & (1 << bit) != 0:
			status_changed.emit(bit as Status, mask & (1 << bit) != 0)


## _process chỉ chạy khi thể lực đang hồi, đang chờ hồi hoặc đang chạy nhanh.
func _update_processing() -> void:
	var active: bool = _sprinting or stamina < MAX_VALUE
	if active != is_processing():
		_step_time = 0.0
		set_process(active)


func _on_time_ticked(_hour: int, _minute: int) -> void:
	var factor: float = GameClock.TICK_MINUTES / 10.0
	if is_sick():
		_sick_minutes_left = maxf(_sick_minutes_left - GameClock.TICK_MINUTES, 0.0)
	var loss: float = 0.0
	if is_starving():
		loss += balance.starving_health_loss_per_10_min * factor
	if is_dehydrated():
		loss += balance.dehydrated_health_loss_per_10_min * factor
	var gain: float = 0.0
	if loss <= 0.0:
		gain = balance.health_regen_per_10_min * factor
	var lost: float = minf(loss, health)
	_apply(
		health - lost + gain,
		hunger - balance.hunger_decay_per_10_min * factor,
		thirst - balance.thirst_decay_per_10_min * factor,
		stamina
	)
	if lost > 0.0:
		damaged.emit(lost)


func _on_stamina_spent(amount: int) -> void:
	spend(amount)
