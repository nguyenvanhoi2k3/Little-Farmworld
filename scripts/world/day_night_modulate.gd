class_name DayNightModulate
extends CanvasModulate
## Phủ màu ngày đêm lên toàn bộ thế giới theo giờ của GameClock.
## Gradient trải từ 6:00 (vị trí 0.0) tới 2:00 sáng (vị trí 1.0):
## vị trí = (giờ - 6) / 20, ví dụ 8:00 → 0.1, 18:00 → 0.6, 21:00 → 0.75.
## UI đặt trong CanvasLayer riêng nên không bị tối theo.
## Ánh sáng (bếp lửa…) đọc get_darkness() để sáng rõ hơn khi trời tối.

const GROUP: StringName = &"day_night"

@export var gradient: Gradient
## Độ sáng (luminance) của màu phủ lúc tối hẳn: get_darkness() = 1 ở mức này.
@export_range(0.0, 1.0, 0.01) var full_dark_luminance: float = 0.46


func _ready() -> void:
	add_to_group(GROUP)
	color = color_at(GameClock.get_day_progress())


func _process(_delta: float) -> void:
	color = color_at(GameClock.get_day_progress())


func color_at(day_progress: float) -> Color:
	if gradient == null:
		return Color.WHITE
	return gradient.sample(clampf(day_progress, 0.0, 1.0))


## Độ tối hiện tại: 0 ban ngày (màu phủ trắng), 1 khi tối hẳn.
func get_darkness() -> float:
	return darkness_of(color)


func darkness_of(tint: Color) -> float:
	if full_dark_luminance >= 1.0:
		return 0.0
	return clampf(inverse_lerp(1.0, full_dark_luminance, tint.get_luminance()), 0.0, 1.0)
