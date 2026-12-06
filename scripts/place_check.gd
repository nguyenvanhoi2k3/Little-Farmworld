class_name PlaceCheck
extends RefCounted
## Kết quả kiểm tra đặt công trình (Structures.can_place): đặt được không và lý do nếu không.

enum Reason {
	NONE,
	INVALID,
	NO_GROUND,
	WATER,
	BUSH,
	OVERLAP,
	PLAYER,
	MAX_COUNT,
}

## Lý do → key dịch của chữ nhỏ dưới hình xem trước.
const REASON_KEYS: Dictionary = {
	Reason.NONE: "",
	Reason.INVALID: "PLACE_BLOCKED_INVALID",
	Reason.NO_GROUND: "PLACE_BLOCKED_NO_GROUND",
	Reason.WATER: "PLACE_BLOCKED_WATER",
	Reason.BUSH: "PLACE_BLOCKED_BUSH",
	Reason.OVERLAP: "PLACE_BLOCKED_OVERLAP",
	Reason.PLAYER: "PLACE_BLOCKED_PLAYER",
	Reason.MAX_COUNT: "PLACE_BLOCKED_MAX_COUNT",
}

var ok: bool = true
var reason: Reason = Reason.NONE


static func make(new_reason: Reason) -> PlaceCheck:
	var check: PlaceCheck = PlaceCheck.new()
	check.reason = new_reason
	check.ok = new_reason == Reason.NONE
	return check


## Key dịch của lý do (rỗng nếu đặt được). UI gọi tr() lúc hiển thị.
func get_reason_key() -> String:
	return str(REASON_KEYS.get(reason, ""))
