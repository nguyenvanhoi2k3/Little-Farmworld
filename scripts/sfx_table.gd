class_name SfxTable
extends Resource
## Bảng âm thanh hiệu ứng: id (snake_case) → AudioStream.
## Id chưa có file thì để giá trị trống; AudioManager bỏ qua im lặng.

@export var sounds: Dictionary[StringName, AudioStream] = {}


## AudioStream của id, hoặc null nếu id chưa có trong bảng hay chưa gắn file.
func get_stream(id: StringName) -> AudioStream:
	return sounds.get(id, null) as AudioStream


func has_id(id: StringName) -> bool:
	return sounds.has(id)
