class_name Hud
extends CanvasLayer
## HUD: đồng hồ góc trên phải (ngày, giờ, biểu tượng mặt trời/mặt trăng, chữ x10 khi tua)
## và thanh Máu, No, Nước, Thể lực góc trên trái (ô trạng thái nằm ngay dưới, xem StatusList).
## Chỉ đọc GameClock, PlayerStats và nghe signal của chúng, không giữ trạng thái game.

@export var bounce_scale: float = 1.1
@export var bounce_duration: float = 0.2
@export var icon_fade_duration: float = 0.6

@export_group("Stats")
## Chỉ số dưới mức này thì biểu tượng nhấp nháy chậm.
@export var low_warning_threshold: float = 25.0
## Độ mờ thấp nhất khi nhấp nháy.
@export_range(0.0, 1.0, 0.05) var blink_min_alpha: float = 0.3
## Thời gian một nhịp nhấp nháy (giây).
@export var blink_period: float = 1.4

## Trạng thái vừa bắt đầu → id âm thanh.
var status_sounds: Dictionary = {
	PlayerStats.Status.HUNGRY: &"stomach_growl",
	PlayerStats.Status.STARVING: &"stomach_growl",
	PlayerStats.Status.THIRSTY: &"throat_dry",
	PlayerStats.Status.DEHYDRATED: &"throat_dry",
	PlayerStats.Status.EXHAUSTED: &"exhausted_breath",
	PlayerStats.Status.WOUNDED: &"low_health",
}

var _bounce_tween: Tween
var _icon_tween: Tween
var _bars: Array[StatBar] = []
var _icons: Array[Control] = []
var _blinks: Array[Tween] = []

@onready var _day_label: Label = %DayLabel
@onready var _time_label: Label = %TimeLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _sun: Control = %Sun
@onready var _moon: Control = %Moon
@onready var _health_bar: StatBar = %HealthBar
@onready var _hunger_bar: StatBar = %HungerBar
@onready var _thirst_bar: StatBar = %ThirstBar
@onready var _stamina_bar: StatBar = %StaminaBar


func _ready() -> void:
	GameClock.time_ticked.connect(_on_time_ticked)
	GameClock.day_started.connect(_on_day_started)
	GameClock.phase_changed.connect(_on_phase_changed)
	GameClock.time_scale_changed.connect(_on_time_scale_changed)
	_day_label.text = _day_text(GameClock.day)
	_time_label.text = GameClock.get_time_text()
	_on_time_scale_changed(GameClock.get_time_scale())
	_show_phase(GameClock.get_phase(), false)
	_bars = [_health_bar, _hunger_bar, _thirst_bar, _stamina_bar]
	_icons = [%HealthIcon, %HungerIcon, %ThirstIcon, %StaminaIcon]
	_blinks = [null, null, null, null]
	PlayerStats.stats_changed.connect(_on_stats_changed)
	PlayerStats.status_changed.connect(_on_status_changed)
	PlayerStats.got_sick.connect(_on_got_sick)
	_show_stats(PlayerStats.health, PlayerStats.hunger, PlayerStats.thirst, PlayerStats.stamina, false)


func get_time_text() -> String:
	return _time_label.text


func get_day_text() -> String:
	return _day_label.text


func is_moon_shown() -> bool:
	return _moon.modulate.a > _sun.modulate.a


func get_health_bar() -> StatBar:
	return _health_bar


func get_hunger_bar() -> StatBar:
	return _hunger_bar


func get_thirst_bar() -> StatBar:
	return _thirst_bar


func get_stamina_bar() -> StatBar:
	return _stamina_bar


## index: 0 Máu, 1 No, 2 Nước, 3 Thể lực.
func is_icon_blinking(index: int) -> bool:
	return _blinks[index] != null and _blinks[index].is_valid()


func _day_text(day: int) -> String:
	return "Ngày %d" % day


func _on_time_ticked(_hour: int, _minute: int) -> void:
	var text: String = GameClock.get_time_text()
	if text == _time_label.text:
		return
	_time_label.text = text
	_bounce_time()


func _on_day_started(day: int) -> void:
	_day_label.text = _day_text(day)


func _on_phase_changed(phase: int) -> void:
	_show_phase(phase, true)


func _on_time_scale_changed(time_scale: float) -> void:
	_speed_label.visible = time_scale > 1.0
	_speed_label.text = "x%d" % roundi(time_scale)


func _bounce_time() -> void:
	if _bounce_tween != null:
		_bounce_tween.kill()
	_time_label.pivot_offset = _time_label.size * 0.5
	_time_label.scale = Vector2.ONE
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(
		_time_label,
		"scale",
		Vector2.ONE * bounce_scale,
		bounce_duration * 0.4
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bounce_tween.tween_property(
		_time_label,
		"scale",
		Vector2.ONE,
		bounce_duration * 0.6
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _show_phase(phase: int, animate: bool) -> void:
	var night: bool = phase == GameClock.Phase.NIGHT
	var sun_alpha: float = 0.0 if night else 1.0
	var moon_alpha: float = 1.0 if night else 0.0
	if _icon_tween != null:
		_icon_tween.kill()
	if not animate:
		_sun.modulate.a = sun_alpha
		_moon.modulate.a = moon_alpha
		return
	_icon_tween = create_tween().set_parallel(true)
	_icon_tween.tween_property(_sun, "modulate:a", sun_alpha, icon_fade_duration)
	_icon_tween.tween_property(_moon, "modulate:a", moon_alpha, icon_fade_duration)


func _on_stats_changed(health: float, hunger: float, thirst: float, stamina: float) -> void:
	_show_stats(health, hunger, thirst, stamina, true)


func _show_stats(health: float, hunger: float, thirst: float, stamina: float, animate: bool) -> void:
	_show_bar(0, health, animate)
	_show_bar(1, hunger, animate)
	_show_bar(2, thirst, animate)
	_show_bar(3, stamina, animate)


func _show_bar(index: int, value: float, animate: bool) -> void:
	_bars[index].set_value(value, animate)
	_blinks[index] = _update_blink(_icons[index], _blinks[index], value < low_warning_threshold)


## Bật/tắt nhấp nháy của icon. Tween lặp chỉ tồn tại khi đang dưới ngưỡng.
func _update_blink(icon: Control, current: Tween, low: bool) -> Tween:
	if low:
		if current != null and current.is_valid():
			return current
		var tween: Tween = create_tween().set_loops()
		tween.tween_property(icon, "modulate:a", blink_min_alpha, blink_period * 0.5)			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(icon, "modulate:a", 1.0, blink_period * 0.5)			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return tween
	if current != null:
		current.kill()
	icon.modulate.a = 1.0
	return null


func _on_status_changed(status: int, active: bool) -> void:
	if active and status_sounds.has(status):
		AudioManager.play_sfx(status_sounds[status])


func _on_got_sick() -> void:
	AudioManager.play_sfx(&"sick")
