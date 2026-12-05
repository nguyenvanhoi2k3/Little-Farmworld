class_name DayNightModulate
extends CanvasModulate
## Phủ màu ngày đêm lên toàn bộ thế giới theo giờ của GameClock.
## Gradient trải từ 6:00 (vị trí 0.0) tới 2:00 sáng (vị trí 1.0):
## vị trí = (giờ - 6) / 20, ví dụ 8:00 → 0.1, 18:00 → 0.6, 21:00 → 0.75.
## UI đặt trong CanvasLayer riêng nên không bị tối theo.

@export var gradient: Gradient


func _ready() -> void:
	color = color_at(GameClock.get_day_progress())


func _process(_delta: float) -> void:
	color = color_at(GameClock.get_day_progress())


func color_at(day_progress: float) -> Color:
	if gradient == null:
		return Color.WHITE
	return gradient.sample(clampf(day_progress, 0.0, 1.0))
