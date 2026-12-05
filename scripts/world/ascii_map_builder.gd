class_name AsciiMapBuilder
extends RefCounted
## Đọc bản đồ dạng chữ (mỗi ký tự một ô) và vẽ lên các TileMapLayer.
## Dòng bắt đầu bằng COMMENT_PREFIX và dòng trống bị bỏ qua.

const COMMENT_PREFIX: String = ";"
const SOURCE_ID: int = 0

const LAYER_WATER: StringName = &"Water"
const LAYER_GROUND: StringName = &"Ground"
const LAYER_DETAILS: StringName = &"Details"
const LAYER_BLOCKERS: StringName = &"Blockers"

const TILE_DEEP_WATER: Vector2i = Vector2i(0, 0)
const TILE_SHALLOW_WATER: Vector2i = Vector2i(1, 0)
const TILE_SAND: Vector2i = Vector2i(2, 0)
const TILE_SILT: Vector2i = Vector2i(3, 0)
const TILE_GRASS: Vector2i = Vector2i(4, 0)
const TILE_SPARSE_GRASS: Vector2i = Vector2i(5, 0)
const TILE_BUSH: Vector2i = Vector2i(6, 0)
const TILE_PEBBLES: Vector2i = Vector2i(7, 0)
const TILE_GRASS_TUFT: Vector2i = Vector2i(8, 0)

## Ký tự -> { tên layer: tọa độ ô trong atlas }. Giữ khớp với bảng ở đầu file bản đồ.
const LEGEND: Dictionary = {
	"~": {LAYER_WATER: TILE_DEEP_WATER},
	"-": {LAYER_WATER: TILE_SHALLOW_WATER},
	".": {LAYER_GROUND: TILE_SAND},
	"%": {LAYER_GROUND: TILE_SILT},
	"\"": {LAYER_GROUND: TILE_GRASS},
	",": {LAYER_GROUND: TILE_SPARSE_GRASS},
	"o": {LAYER_GROUND: TILE_SAND, LAYER_DETAILS: TILE_PEBBLES},
	"t": {LAYER_GROUND: TILE_GRASS, LAYER_DETAILS: TILE_GRASS_TUFT},
	"#": {LAYER_GROUND: TILE_GRASS, LAYER_BLOCKERS: TILE_BUSH},
	"B": {LAYER_GROUND: TILE_GRASS, LAYER_BLOCKERS: TILE_BUSH},
}


## Tách văn bản thành các hàng bản đồ (bỏ chú thích và dòng trống).
static func parse_rows(text: String) -> PackedStringArray:
	var rows: PackedStringArray = []
	for line: String in text.split("\n"):
		var row: String = line.strip_edges(false, true)
		if row.is_empty() or row.begins_with(COMMENT_PREFIX):
			continue
		rows.append(row)
	return rows


## Kích thước bản đồ (số ô) theo hàng dài nhất.
static func get_size(rows: PackedStringArray) -> Vector2i:
	var width: int = 0
	for row: String in rows:
		width = maxi(width, row.length())
	return Vector2i(width, rows.size())


## Xóa các layer rồi vẽ lại theo rows. Trả về số ký tự không có trong LEGEND.
static func build(rows: PackedStringArray, layers: Dictionary) -> int:
	for layer: TileMapLayer in layers.values():
		layer.clear()

	var unknown_count: int = 0
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var symbol: String = row[x]
			if not LEGEND.has(symbol):
				unknown_count += 1
				push_warning("Ký tự lạ '%s' tại ô (%d, %d)" % [symbol, x, y])
				continue
			var tiles: Dictionary = LEGEND[symbol]
			for layer_name: StringName in tiles:
				var layer: TileMapLayer = layers.get(layer_name) as TileMapLayer
				if layer == null:
					continue
				var atlas_coords: Vector2i = tiles[layer_name]
				layer.set_cell(Vector2i(x, y), SOURCE_ID, atlas_coords)
	return unknown_count
