class_name Hud
extends CanvasLayer
## HUD: đồng hồ góc trên phải (ngày, giờ, biểu tượng mặt trời/mặt trăng, chữ x10 khi tua).
## Chỉ đọc GameClock và nghe signal của nó, không giữ trạng thái game.

@export var bounce_scale: float = 1.1
@export var bounce_duration: float = 0.2
@export var icon_fade_duration: float = 0.6

var _bounce_tween: Tween
var _icon_tween: Tween

@onready var _day_label: Label = %DayLabel
@onready var _time_label: Label = %TimeLabel
@onready var _speed_label: Label = %SpeedLabel
@onready var _sun: Control = %Sun
@onready var _moon: Control = %Moon


func _ready() -> void:
	GameClock.time_ticked.connect(_on_time_ticked)
	GameClock.day_started.connect(_on_day_started)
	GameClock.phase_changed.connect(_on_phase_changed)
	GameClock.time_scale_changed.connect(_on_time_scale_changed)
	_day_label.text = _day_text(GameClock.day)
	_time_label.text = GameClock.get_time_text()
	_on_time_scale_changed(GameClock.get_time_scale())
	_show_phase(GameClock.get_phase(), false)


func get_time_text() -> String:
	return _time_label.text


func get_day_text() -> String:
	return _day_label.text


func is_moon_shown() -> bool:
	return _moon.modulate.a > _sun.modulate.a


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
