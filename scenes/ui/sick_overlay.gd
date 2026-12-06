class_name SickOverlay
extends CanvasLayer
## Màn hình ngả xanh nhẹ khi đau bụng. Nghe PlayerStats.sick_changed, mờ vào/ra bằng tween.
## Hết đau bụng thì ẩn hẳn layer (không vẽ gì).

@export var fade_in_duration: float = 1.5
@export var fade_out_duration: float = 2.0

var _tween: Tween

@onready var _tint: ColorRect = $Tint


func _ready() -> void:
	PlayerStats.sick_changed.connect(_on_sick_changed)
	_tint.modulate.a = 1.0 if PlayerStats.is_sick() else 0.0
	visible = PlayerStats.is_sick()


func is_active() -> bool:
	return visible


func _on_sick_changed(is_sick: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if is_sick:
		visible = true
		_tween.tween_property(_tint, "modulate:a", 1.0, fade_in_duration)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	_tween.tween_property(_tint, "modulate:a", 0.0, fade_out_duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(hide)
