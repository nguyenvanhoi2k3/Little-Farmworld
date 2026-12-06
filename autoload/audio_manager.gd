extends Node
## AudioManager (autoload): phát mọi âm thanh hiệu ứng qua play_sfx(id, position).
## Tra id trong data/audio/sfx_table.tres. Dùng pool AudioStreamPlayer tạo sẵn,
## không tạo node mới mỗi lần phát. Id chưa có file thì bỏ qua im lặng
## (bản debug cảnh báo một lần cho mỗi id).

const SFX_TABLE: SfxTable = preload("res://data/audio/sfx_table.tres")
const SFX_BUS: StringName = &"SFX"

@export var table: SfxTable = SFX_TABLE
## Số player cho âm có vị trí trong thế giới (đánh, nhặt, vứt…).
@export_range(1, 32, 1) var positional_pool_size: int = 12
## Số player cho âm không vị trí (UI, trạng thái nhân vật).
@export_range(1, 16, 1) var global_pool_size: int = 6
## Độ lệch pitch ngẫu nhiên mỗi lần phát (0.06 = ±6%) để tiếng lặp lại không nhàm.
@export_range(0.0, 0.3, 0.01) var pitch_variation: float = 0.06

var _positional_players: Array[AudioStreamPlayer2D] = []
var _global_players: Array[AudioStreamPlayer] = []
var _next_positional: int = 0
var _next_global: int = 0
var _warned_ids: Dictionary[StringName, bool] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i: int in positional_pool_size:
		var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player.bus = SFX_BUS
		add_child(player)
		_positional_players.append(player)
	for i: int in global_pool_size:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_global_players.append(player)


## Phát âm id. position là Vector2 (tọa độ thế giới) thì phát có vị trí; null thì phát không vị trí.
## Trả true nếu đã phát.
func play_sfx(id: StringName, position: Variant = null) -> bool:
	if id == &"":
		return false
	var stream: AudioStream = table.get_stream(id) if table != null else null
	if stream == null:
		_warn_missing(id)
		return false
	var pitch: float = 1.0 + _rng.randf_range(-pitch_variation, pitch_variation)
	if position is Vector2:
		var player: AudioStreamPlayer2D = _take_positional()
		player.stream = stream
		player.global_position = position
		player.pitch_scale = pitch
		player.play()
	else:
		var player: AudioStreamPlayer = _take_global()
		player.stream = stream
		player.pitch_scale = pitch
		player.play()
	return true


func _take_positional() -> AudioStreamPlayer2D:
	for i: int in _positional_players.size():
		var index: int = (_next_positional + i) % _positional_players.size()
		if not _positional_players[index].playing:
			_next_positional = (index + 1) % _positional_players.size()
			return _positional_players[index]
	var oldest: AudioStreamPlayer2D = _positional_players[_next_positional]
	_next_positional = (_next_positional + 1) % _positional_players.size()
	return oldest


func _take_global() -> AudioStreamPlayer:
	for i: int in _global_players.size():
		var index: int = (_next_global + i) % _global_players.size()
		if not _global_players[index].playing:
			_next_global = (index + 1) % _global_players.size()
			return _global_players[index]
	var oldest: AudioStreamPlayer = _global_players[_next_global]
	_next_global = (_next_global + 1) % _global_players.size()
	return oldest


func _warn_missing(id: StringName) -> void:
	if not OS.is_debug_build() or _warned_ids.has(id):
		return
	_warned_ids[id] = true
	if table != null and table.has_id(id):
		print_rich("[color=gray]Âm thanh '%s' chưa có file (data/audio/sfx_table.tres)[/color]" % id)
	else:
		push_warning("Âm thanh '%s' chưa có trong data/audio/sfx_table.tres" % id)
