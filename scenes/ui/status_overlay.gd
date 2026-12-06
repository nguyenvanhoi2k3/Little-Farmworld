class_name StatusOverlay
extends CanvasLayer
## Lớp phủ màn hình theo một trạng thái của PlayerStats: ngả xanh khi đau bụng,
## đỏ ở viền khi máu thấp. Mờ vào/ra bằng tween; hết trạng thái thì ẩn hẳn layer.
## Lớp phủ đầu tiên là node con "Tint" (ColorRect hoặc TextureRect).

## Trạng thái bật lớp phủ (theo PlayerStats.Status).
@export_enum("HUNGRY", "STARVING", "THIRSTY", "DEHYDRATED", "EXHAUSTED", "SICK", "WOUNDED")
var status: int = 5
@export var fade_in_duration: float = 1.5
@export var fade_out_duration: float = 2.0
## Lóe lên mỗi lần mất máu (dùng cho lớp đỏ).
@export var flash_on_damage: bool = false
@export_range(0.0, 1.0, 0.05) var flash_alpha: float = 0.7
@export var flash_duration: float = 0.45

var _tween: Tween

@onready var _tint: CanvasItem = $Tint


func _ready() -> void:
	PlayerStats.status_changed.connect(_on_status_changed)
	if flash_on_damage:
		PlayerStats.damaged.connect(_on_damaged)
	var active: bool = PlayerStats.has_status(status)
	_tint.modulate.a = 1.0 if active else 0.0
	visible = active


func is_active() -> bool:
	return visible


func _on_status_changed(changed: int, active: bool) -> void:
	if changed != status:
		return
	_fade_to(1.0 if active else 0.0, fade_in_duration if active else fade_out_duration)


func _on_damaged(_amount: float) -> void:
	var rest_alpha: float = 1.0 if PlayerStats.has_status(status) else 0.0
	if _tween != null:
		_tween.kill()
	visible = true
	_tint.modulate.a = maxf(_tint.modulate.a, flash_alpha)
	_fade_to(rest_alpha, flash_duration)


func _fade_to(alpha: float, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	visible = true
	_tween = create_tween()
	_tween.tween_property(_tint, "modulate:a", alpha, duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if alpha <= 0.0:
		_tween.tween_callback(hide)
