class_name StructureData
extends Resource
## Định nghĩa một loại công trình đặt xuống thế giới (bếp lửa, lều…).
## Mỗi loại là một file .tres trong data/structures/, tra bằng StructureDB.
## Công trình nối với item qua trường item (một chiều): từ item tìm ngược bằng StructureDB.for_item(),
## nên ItemData không cần trỏ lại (hai file .tres trỏ vòng vào nhau thì Godot không nạp được).
##
## Trạng thái riêng từng loại (nhiên liệu của bếp…) là Dictionary nằm trong autoload Structures.
## Loại có trạng thái thì kế thừa script này và viết lại make_state / sanitize_state / advance_state.

@export var id: StringName = &""
## Item tương ứng: đặt xuống thì trừ 1 món này.
@export var item: ItemData
## Số ô chiếm (rộng x cao), tính từ ô neo ở góc trên trái.
@export var footprint: Vector2i = Vector2i.ONE
## Scene của công trình (gốc là StructureNode).
@export var scene: PackedScene
## Tháo ra thì hoàn lại phần này của nguyên liệu trong công thức (làm tròn xuống).
@export_range(0.0, 1.0, 0.05) var dismantle_refund_ratio: float = 0.5
## Số cái tối đa được đặt cùng lúc. 0 = không giới hạn.
@export_range(0, 99, 1) var max_count: int = 0


func is_valid() -> bool:
	return id != &"" and item != null and scene != null and footprint.x > 0 and footprint.y > 0


func has_count_limit() -> bool:
	return max_count > 0


## Các ô công trình chiếm khi neo ở anchor (góc trên trái).
func get_cells(anchor: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in footprint.y:
		for x: int in footprint.x:
			cells.append(anchor + Vector2i(x, y))
	return cells


## Trạng thái lúc vừa đặt xuống.
func make_state() -> Dictionary:
	return {}


## Trạng thái hợp lệ dựng từ dữ liệu đã lưu (bỏ khóa lạ, chặn giá trị sai).
func sanitize_state(_saved: Dictionary) -> Dictionary:
	return make_state()


## Cho thời gian trôi minutes phút game. Sửa thẳng state; trả true nếu có đổi.
func advance_state(_state: Dictionary, _minutes: float) -> bool:
	return false
