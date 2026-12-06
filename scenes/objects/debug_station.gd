class_name DebugStation
extends Node2D
## Trạm chế tạo tạm (khối cam) để thử công thức cần trạm, bấm F5 trong bản debug để đặt cạnh nhân vật.
## TODO việc 1.8: thay bằng bếp lửa thật (scene bếp lửa đặt xuống đất, có cháy/tắt).

@export var station_id: StringName = &"campfire"
@export var active: bool = true


func get_station_id() -> StringName:
	return station_id


func is_station_active() -> bool:
	return active
