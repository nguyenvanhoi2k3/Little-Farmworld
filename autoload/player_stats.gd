extends Node
## PlayerStats (autoload): chỉ số Đói (hunger, 100 = no) và Thể lực (stamina) của người chơi.
## Đói giảm theo GameClock.time_ticked (không dùng _process). Ăn qua EventBus.item_consumed,
## tốn thể lực qua EventBus.stamina_spent. Số liệu cân bằng ở data/balance/survival_balance.tres.
## Các signal của hệ thống khai báo ngay tại đây (xem CLAUDE.md, mục Signal).

signal stats_changed(hunger: float, stamina: float, max_stamina: float)
## No vừa tụt xuống dưới hungry_threshold.
signal became_hungry
## No vừa về 0.
signal became_starving
## Vừa kiệt sức: thể lực về 0, hoặc định làm mà không đủ thể lực.
## Hết kiệt sức khi thể lực tăng lên lại (xem is_exhausted).
signal exhausted
## Vừa bị đau bụng vì ăn đồ sống.
signal got_sick
## Bắt đầu hoặc hết đau bụng (cả khi nạp game).
signal sick_changed(is_sick: bool)

const MAX_VALUE: float = 100.0
const KEY_HUNGER: String = "hunger"
const KEY_STAMINA: String = "stamina"
const KEY_SICK_MINUTES: String = "sick_minutes_left"
const EPSILON: float = 0.0001

@export var balance: SurvivalBalance = preload("res://data/balance/survival_balance.tres")

var hunger: float = MAX_VALUE
var stamina: float = MAX_VALUE

var _sick_minutes_left: float = 0.0
var _exhausted: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	GameClock.time_ticked.connect(_on_time_ticked)
	EventBus.item_consumed.connect(eat)
	EventBus.stamina_spent.connect(_on_stamina_spent)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event.is_action_pressed(&"debug_stats_low"):
		debug_set_low()
		get_viewport().set_input_as_handled()


## Thể lực tối đa hiện tại: bị giới hạn ở hungry_stamina_cap khi đang đói.
func get_max_stamina() -> float:
	return _max_stamina_for(hunger)


func is_hungry() -> bool:
	return hunger < balance.hungry_threshold


func is_starving() -> bool:
	return hunger <= 0.0


func is_exhausted() -> bool:
	return _exhausted


func is_sick() -> bool:
	return _sick_minutes_left > 0.0


func get_sick_minutes_left() -> float:
	return _sick_minutes_left


## Hệ số nhân tốc độ đi: chậm lại khi no về 0.
func get_speed_multiplier() -> float:
	if is_starving():
		return balance.starving_speed_multiplier
	return 1.0


func can_spend(cost: float) -> bool:
	return cost <= 0.0 or stamina + EPSILON >= cost


## Trừ cost thể lực. Không đủ thì không trừ, báo kiệt sức và trả false.
func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if not can_spend(cost):
		mark_exhausted()
		return false
	_apply(hunger, stamina - cost)
	return true


## Báo kiệt sức (vd. định đánh mà không đủ thể lực). Chỉ phát exhausted lần đầu,
## cho tới khi thể lực tăng lên lại.
func mark_exhausted() -> void:
	if _exhausted:
		return
	_exhausted = true
	exhausted.emit()


## Ăn item: cộng no và thể lực (không vượt tối đa). Đồ có sick_chance thì bốc thăm đau bụng.
func eat(item: ItemData) -> void:
	if item == null:
		return
	var new_hunger: float = clampf(hunger + item.hunger_restore, 0.0, MAX_VALUE)
	var new_stamina: float = minf(stamina + item.stamina_restore, _max_stamina_for(new_hunger))
	var sick: bool = item.sick_chance > 0.0 and _rng.randf() < item.sick_chance
	if sick:
		new_stamina -= balance.sick_stamina_loss
	_apply(new_hunger, new_stamina)
	if sick:
		_start_sickness()


## Qua đêm (việc 1.9 gọi khi ngủ hoặc ngất): trừ hunger_loss điểm no,
## restore_full thì hồi đầy thể lực (theo mức tối đa sau khi trừ no). Hết đau bụng.
func apply_overnight(hunger_loss: float, restore_full: bool) -> void:
	var new_hunger: float = clampf(hunger - maxf(hunger_loss, 0.0), 0.0, MAX_VALUE)
	var new_stamina: float = _max_stamina_for(new_hunger) if restore_full else stamina
	_end_sickness()
	_apply(new_hunger, new_stamina)


## Đặt thẳng giá trị (debug, test). Vẫn phát các signal ngưỡng như khi chơi.
func set_values(new_hunger: float, new_stamina: float) -> void:
	_apply(new_hunger, new_stamina)


## Về trạng thái đầu game: no đầy, thể lực đầy, không đau bụng.
func reset() -> void:
	_exhausted = false
	_end_sickness()
	_apply(MAX_VALUE, MAX_VALUE)


## F4 (chỉ bản debug): đói về 20, thể lực về 10 để thử nhanh trạng thái đói/mệt.
func debug_set_low() -> void:
	set_values(20.0, 10.0)


func to_dict() -> Dictionary:
	return {
		KEY_HUNGER: hunger,
		KEY_STAMINA: stamina,
		KEY_SICK_MINUTES: _sick_minutes_left,
	}


func from_dict(data: Dictionary) -> void:
	hunger = clampf(float(data.get(KEY_HUNGER, MAX_VALUE)), 0.0, MAX_VALUE)
	stamina = clampf(float(data.get(KEY_STAMINA, MAX_VALUE)), 0.0, get_max_stamina())
	_sick_minutes_left = maxf(float(data.get(KEY_SICK_MINUTES, 0.0)), 0.0)
	_exhausted = stamina <= 0.0
	stats_changed.emit(hunger, stamina, get_max_stamina())
	sick_changed.emit(is_sick())


func _max_stamina_for(hunger_value: float) -> float:
	if hunger_value < balance.hungry_threshold:
		return minf(balance.hungry_stamina_cap, MAX_VALUE)
	return MAX_VALUE


## Gán giá trị mới (kẹp trong giới hạn, thể lực kẹp theo mức tối đa mới),
## phát các signal ngưỡng rồi stats_changed nếu có gì đổi.
func _apply(new_hunger: float, new_stamina: float) -> void:
	var was_hungry: bool = is_hungry()
	var was_starving: bool = is_starving()
	var old_hunger: float = hunger
	var old_stamina: float = stamina
	var old_max: float = get_max_stamina()
	hunger = clampf(new_hunger, 0.0, MAX_VALUE)
	stamina = clampf(new_stamina, 0.0, get_max_stamina())
	if stamina > old_stamina:
		_exhausted = false
	if is_hungry() and not was_hungry:
		became_hungry.emit()
	if is_starving() and not was_starving:
		became_starving.emit()
	if stamina <= 0.0 and old_stamina > 0.0:
		mark_exhausted()
	if hunger != old_hunger or stamina != old_stamina or get_max_stamina() != old_max:
		stats_changed.emit(hunger, stamina, get_max_stamina())


func _start_sickness() -> void:
	var was_sick: bool = is_sick()
	_sick_minutes_left = maxf(balance.sick_duration_minutes, 0.0)
	got_sick.emit()
	if is_sick() and not was_sick:
		sick_changed.emit(true)


func _end_sickness() -> void:
	if not is_sick():
		return
	_sick_minutes_left = 0.0
	sick_changed.emit(false)


func _on_time_ticked(_hour: int, _minute: int) -> void:
	if is_sick():
		_sick_minutes_left = maxf(_sick_minutes_left - GameClock.TICK_MINUTES, 0.0)
		if not is_sick():
			sick_changed.emit(false)
	var decay: float = balance.hunger_decay_per_10_min * GameClock.TICK_MINUTES / 10.0
	_apply(hunger - decay, stamina)


func _on_stamina_spent(amount: int) -> void:
	spend(amount)
