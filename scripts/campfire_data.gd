class_name CampfireData
extends StructureData
## Bếp lửa: trạng thái là số phút game còn cháy ("fuel"). Hết nhiên liệu thì tắt.
## Nhóm lại hoặc thêm củi tốn fuel_cost món fuel_item.

const KEY_FUEL: String = "fuel"

## Thời gian cháy khi vừa đặt hoặc vừa nhóm lại (phút game; 1200 = một ngày game).
@export var burn_minutes: float = 1200.0
## Thêm củi lúc đang cháy thì cộng thêm chừng này phút.
@export var feed_minutes: float = 1200.0
## Thời gian cháy tối đa dồn được (phút game; 2400 = hai ngày game).
@export var max_burn_minutes: float = 2400.0
## Nhiên liệu để nhóm lửa và thêm củi.
@export var fuel_item: ItemData
@export_range(1, 20, 1) var fuel_cost: int = 2


func make_state() -> Dictionary:
	return {
		KEY_FUEL: burn_minutes,
	}


func sanitize_state(saved: Dictionary) -> Dictionary:
	return {
		KEY_FUEL: clampf(float(saved.get(KEY_FUEL, burn_minutes)), 0.0, max_burn_minutes),
	}


func advance_state(state: Dictionary, minutes: float) -> bool:
	var fuel: float = get_fuel(state)
	if fuel <= 0.0 or minutes <= 0.0:
		return false
	state[KEY_FUEL] = maxf(fuel - minutes, 0.0)
	return true


func get_fuel(state: Dictionary) -> float:
	return float(state.get(KEY_FUEL, 0.0))


func is_burning(state: Dictionary) -> bool:
	return get_fuel(state) > 0.0


## Còn thêm củi được không (đang tắt thì luôn nhóm được).
func can_feed(state: Dictionary) -> bool:
	return get_fuel(state) < max_burn_minutes


## Nhóm lửa (đang tắt) hoặc thêm củi (đang cháy). Không trừ đồ: người gọi lo phần đó.
func feed(state: Dictionary) -> void:
	if is_burning(state):
		state[KEY_FUEL] = minf(get_fuel(state) + feed_minutes, max_burn_minutes)
	else:
		state[KEY_FUEL] = minf(burn_minutes, max_burn_minutes)
