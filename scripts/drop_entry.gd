class_name DropEntry
extends Resource
## Một dòng đồ rơi khi hái xong tài nguyên: item, số lượng từ min tới max, xác suất rơi.

@export var item: ItemData
@warning_ignore("shadowed_global_identifier")
@export_range(0, 99, 1) var min: int = 1
@warning_ignore("shadowed_global_identifier")
@export_range(0, 99, 1) var max: int = 1
## Xác suất dòng này rơi ra (0–1). 1 = luôn rơi.
@export_range(0.0, 1.0, 0.01) var chance: float = 1.0


## Bốc thăm số lượng rơi ra (0 nếu trượt xác suất).
func roll(rng: RandomNumberGenerator) -> int:
	if item == null or rng.randf() >= chance:
		return 0
	var low: int = mini(min, max)
	var high: int = maxi(min, max)
	return rng.randi_range(low, high)
