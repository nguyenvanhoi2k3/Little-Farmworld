extends Node
## AudioManager (autoload): phát mọi âm thanh hiệu ứng qua play_sfx(id, position).
## Tra id trong data/audio/sfx_table.tres. Dùng pool AudioStreamPlayer tạo sẵn,
## không tạo node mới mỗi lần phát. Id chưa có file thì bỏ qua im lặng
## (bản debug cảnh báo một lần cho mỗi id).
##
## Âm lặp theo vị trí (lửa tí tách…): start_loop(id, position, max_distance) đăng ký một nguồn âm.
## Cứ loop_check_interval giây xét lại một lần: nguồn nào trong max_distance quanh người nghe
## (camera) thì được mượn một player trong pool lặp để phát, ra xa thì trả player lại.
## File âm cần bật loop khi import. Không có nguồn nào thì bộ hẹn giờ dừng hẳn.

const SFX_TABLE: SfxTable = preload("res://data/audio/sfx_table.tres")
const SFX_BUS: StringName = &"SFX"
const LOOP_ID: String = "id"
const LOOP_POSITION: String = "position"
const LOOP_DISTANCE: String = "max_distance"

@export var table: SfxTable = SFX_TABLE
## Số player cho âm có vị trí trong thế giới (đánh, nhặt, vứt…).
@export_range(1, 32, 1) var positional_pool_size: int = 12
## Số player cho âm không vị trí (UI, trạng thái nhân vật).
@export_range(1, 16, 1) var global_pool_size: int = 6
## Độ lệch pitch ngẫu nhiên mỗi lần phát (0.06 = ±6%) để tiếng lặp lại không nhàm.
@export_range(0.0, 0.3, 0.01) var pitch_variation: float = 0.06
## Số player cho âm lặp theo vị trí (tối đa chừng này nguồn kêu cùng lúc).
@export_range(1, 8, 1) var loop_pool_size: int = 4
## Bao lâu xét lại khoảng cách các nguồn âm lặp một lần (giây).
@export var loop_check_interval: float = 0.4

var _positional_players: Array[AudioStreamPlayer2D] = []
var _global_players: Array[AudioStreamPlayer] = []
var _next_positional: int = 0
var _next_global: int = 0
var _warned_ids: Dictionary[StringName, bool] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _loop_players: Array[AudioStreamPlayer2D] = []
var _loop_owner: Array[int] = []
var _loops: Dictionary[int, Dictionary] = {}
var _next_loop_handle: int = 1
var _loop_timer: Timer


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
	for i: int in loop_pool_size:
		var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player.bus = SFX_BUS
		add_child(player)
		_loop_players.append(player)
		_loop_owner.append(0)
	_loop_timer = Timer.new()
	_loop_timer.wait_time = loop_check_interval
	_loop_timer.timeout.connect(_on_loop_timer_timeout)
	add_child(_loop_timer)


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


## Đăng ký nguồn âm lặp id tại position, nghe được trong max_distance pixel quanh người nghe.
## Trả handle (> 0) để gọi stop_loop.
func start_loop(id: StringName, position: Vector2, max_distance: float = 448.0) -> int:
	var handle: int = _next_loop_handle
	_next_loop_handle += 1
	_loops[handle] = {
		LOOP_ID: id,
		LOOP_POSITION: position,
		LOOP_DISTANCE: maxf(max_distance, 1.0),
	}
	if _loop_timer != null and _loop_timer.is_stopped():
		_loop_timer.start(loop_check_interval)
	return handle


func stop_loop(handle: int) -> void:
	if not _loops.has(handle):
		return
	_loops.erase(handle)
	_release_loop_player(handle)
	if _loops.is_empty() and _loop_timer != null:
		_loop_timer.stop()


func has_loop(handle: int) -> bool:
	return _loops.has(handle)


## Số nguồn âm lặp đang thật sự phát (đã mượn player).
func get_playing_loop_count() -> int:
	var playing: int = 0
	for owner: int in _loop_owner:
		if owner != 0:
			playing += 1
	return playing


## Xét lại nguồn nào được phát theo vị trí người nghe (bộ hẹn giờ gọi; test gọi thẳng).
func update_loops(listener: Vector2) -> void:
	for handle: int in _loops:
		var loop: Dictionary = _loops[handle]
		var position: Vector2 = loop[LOOP_POSITION]
		var max_distance: float = loop[LOOP_DISTANCE]
		var stream: AudioStream = table.get_stream(loop[LOOP_ID]) if table != null else null
		var in_range: bool = stream != null and position.distance_squared_to(listener) <= max_distance * max_distance
		var index: int = _loop_owner.find(handle)
		if in_range and index == -1:
			index = _loop_owner.find(0)
			if index == -1:
				continue
			var player: AudioStreamPlayer2D = _loop_players[index]
			_loop_owner[index] = handle
			player.stream = stream
			player.global_position = position
			player.max_distance = max_distance
			player.play()
		elif not in_range and index != -1:
			_release_loop_player(handle)


func _on_loop_timer_timeout() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	update_loops(camera.get_screen_center_position())


func _release_loop_player(handle: int) -> void:
	var index: int = _loop_owner.find(handle)
	if index == -1:
		return
	_loop_owner[index] = 0
	_loop_players[index].stop()
	_loop_players[index].stream = null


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
