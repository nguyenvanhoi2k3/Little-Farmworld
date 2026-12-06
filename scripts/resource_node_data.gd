class_name ResourceNodeData
extends Resource
## Định nghĩa một loại tài nguyên hái lượm trên bản đồ (bụi quả, lùm tre…).
## Mỗi loại là một file .tres trong data/resources/, tên file trùng id.
## Thêm loại mới: tạo .tres + scene hình, không cần sửa code.

enum Tool {
	HAND,
	MACHETE,
}

## Công cụ → id item phải cầm trên hotbar. HAND không cần item.
const TOOL_ITEM_IDS: Dictionary = {
	Tool.MACHETE: &"machete",
}

@export var id: StringName = &""
@export var display_name: String = ""
## Chữ hành động trên nhãn gợi ý, ví dụ "Hái", "Chặt".
@export var action_verb: String = "Hái"

@export_group("Harvest")
@export_range(1, 20, 1) var hits_to_harvest: int = 1
@export var required_tool: Tool = Tool.HAND
## Thể lực tốn mỗi lần đánh.
@export_range(0, 50, 1) var stamina_cost: int = 1
@export var drops: Array[DropEntry] = []
## Số ngày để mọc lại sau khi hái hết. 0 = không mọc lại.
@export_range(0, 30, 1) var regrow_days: int = 0

@export_group("Shape")
## Có chặn đường người chơi không (va chạm layer "resource").
@export var blocks_movement: bool = false
## Bán kính va chạm ở gốc (pixel), dùng khi blocks_movement.
@export_range(4.0, 64.0, 1.0) var collision_radius: float = 16.0
## Bán kính vùng để InteractZone của người chơi tìm thấy (pixel).
@export_range(8.0, 96.0, 1.0) var interact_radius: float = 24.0

@export_group("Visual")
## Hình khi còn tài nguyên.
@export var visual_scene: PackedScene
## Hình khi đã hái. Để trống thì vật biến mất cho tới khi mọc lại.
@export var depleted_visual_scene: PackedScene
## Độ cao điểm bị đánh tính từ gốc (pixel): mảnh vụn bắn ra và vùng tương tác đặt ở đây.
@export_range(0.0, 120.0, 1.0) var hit_height: float = 16.0
## Độ cao nhãn gợi ý phím tính từ gốc (pixel), nên cao hơn đỉnh hình một chút.
@export_range(0.0, 240.0, 1.0) var prompt_height: float = 48.0
## Màu mảnh vụn bắn ra khi đánh.
@export var debris_color: Color = Color(0.45, 0.6, 0.3)
## Góc đung đưa theo gió (độ). 0 = đứng yên.
@export_range(0.0, 10.0, 0.1) var sway_degrees: float = 0.0
## Lần đánh cuối: đổ nghiêng rồi mờ biến, rung màn hình (tre, cọ).
## Tắt thì xẹp nhẹ rồi đổi sang hình đã hái.
@export var topples: bool = false

@export_group("Sound")
## Id âm thanh mỗi lần đánh trúng (xem data/audio/sfx_table.tres).
@export var hit_sfx: StringName = &""
## Id âm thanh khi hái xong (tre, cọ: lúc đổ chạm đất). Để trống thì không phát.
@export var harvest_sfx: StringName = &""


func regrows() -> bool:
	return regrow_days > 0


## Công cụ ứng với món đang cầm (dao rựa → MACHETE, còn lại → HAND).
static func tool_for_item(item: ItemData) -> Tool:
	if item == null:
		return Tool.HAND
	for tool: Tool in TOOL_ITEM_IDS:
		if TOOL_ITEM_IDS[tool] == item.id:
			return tool
	return Tool.HAND


## Tên công cụ để hiện thông báo, ví dụ "dao rựa".
static func tool_display_name(tool: Tool) -> String:
	var item_id: StringName = TOOL_ITEM_IDS.get(tool, &"")
	var item: ItemData = ItemDB.get_item(item_id) if item_id != &"" else null
	if item == null:
		return "tay"
	return item.display_name.to_lower()
