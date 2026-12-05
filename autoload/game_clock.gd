extends Node
## GameClock (autoload): giờ trong game, ngày và phase ngày đêm.
## Một ngày chạy từ 6:00 tới 2:00 sáng hôm sau (20 giờ game = 1200 phút game).
## Thời gian lưu là số phút game đã trôi trong ngày (float), cộng theo delta.
## Các signal của đồng hồ khai báo ngay tại đây (xem CLAUDE.md, mục Signal).

enum Phase {
	DAWN,
	DAY,
	DUSK,
	NIGHT,
}

## Mỗi 10 phút game một lần (giờ hiển thị đã làm tròn xuống bội số 10).
signal time_ticked(hour: int, minute: int)
signal hour_passed(hour: int)
signal phase_changed(phase: Phase)
signal day_started(day: int)
signal day_ended(day: int)
## Tốc độ thời gian đổi (1.0 bình thường, 10.0 khi tua debug).
signal time_scale_changed(time_scale: float)

const DAY_START_MINUTE: int = 6 * 60
const DAY_LENGTH_MINUTES: int = 20 * 60
const TICK_MINUTES: int = 10
const CLOCK_MINUTES: int = 24 * 60
const DAWN_END_ELAPSED: int = 2 * 60
const DAY_END_ELAPSED: int = 11 * 60
const DUSK_END_ELAPSED: int = 14 * 60
const SNAP_EPSILON: float = 0.0001

## Số giây thật cho một phút game (0.7 → một ngày khoảng 14 phút thật).
@export var seconds_per_game_minute: float = 0.7
## Hệ số tua khi bấm F2 (chỉ bản debug).
@export var fast_forward_multiplier: float = 10.0

var day: int = 1

var _minutes: float = 0.0
var _paused: bool = false
var _time_scale: float = 1.0
var _phase: Phase = Phase.DAWN


## Phase theo số phút đã trôi trong ngày:
## DAWN 6–8, DAY 8–17, DUSK 17–20, NIGHT 20–2.
static func phase_for_elapsed(elapsed_minutes: float) -> Phase:
	if elapsed_minutes < DAWN_END_ELAPSED:
		return Phase.DAWN
	if elapsed_minutes < DAY_END_ELAPSED:
		return Phase.DAY
	if elapsed_minutes < DUSK_END_ELAPSED:
		return Phase.DUSK
	return Phase.NIGHT


func _process(delta: float) -> void:
	advance(delta * _time_scale)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event.is_action_pressed(&"debug_time_fast"):
		toggle_fast_forward()
		get_viewport().set_input_as_handled()


## Cho thời gian trôi thêm real_seconds giây thật (đã nhân tốc độ tua nếu có).
func advance(real_seconds: float) -> void:
	if _paused or real_seconds <= 0.0 or seconds_per_game_minute <= 0.0:
		return
	var remaining: float = _snap(real_seconds / seconds_per_game_minute)
	while remaining > 0.0 and not _paused:
		var next_tick: float = (floorf(_minutes / TICK_MINUTES) + 1.0) * TICK_MINUTES
		var to_next: float = next_tick - _minutes
		if remaining < to_next:
			_minutes += remaining
			return
		_minutes = next_tick
		remaining -= to_next
		if _minutes >= DAY_LENGTH_MINUTES:
			# TODO(việc 1.9): thay bằng ngất xỉu và tỉnh dậy ở lều thay vì tự sang sáng.
			skip_to_morning()
			return
		_emit_time_signals()


## Sang 6:00 ngày kế: phát day_ended rồi day_started.
func skip_to_morning() -> void:
	day_ended.emit(day)
	day += 1
	_minutes = 0.0
	day_started.emit(day)
	_emit_time_signals()


func pause() -> void:
	_paused = true


func resume() -> void:
	_paused = false


func is_paused() -> bool:
	return _paused


func set_fast_forward(enabled: bool) -> void:
	var new_scale: float = fast_forward_multiplier if enabled else 1.0
	if is_equal_approx(new_scale, _time_scale):
		return
	_time_scale = new_scale
	time_scale_changed.emit(_time_scale)


func toggle_fast_forward() -> void:
	set_fast_forward(not is_fast_forward())


func is_fast_forward() -> bool:
	return _time_scale > 1.0


func get_time_scale() -> float:
	return _time_scale


## Giờ trên đồng hồ (0–23). Sau nửa đêm là 0, 1.
func get_hour() -> int:
	return int(_clock_minute() / 60.0)


## Phút hiển thị, làm tròn xuống bội số 10 (0, 10, 20…).
func get_minute() -> int:
	var minute: int = _clock_minute() % 60
	return minute - minute % TICK_MINUTES


## Chuỗi giờ hiển thị, ví dụ "6:40".
func get_time_text() -> String:
	return "%d:%02d" % [get_hour(), get_minute()]


func get_phase() -> Phase:
	return _phase


## Số phút game đã trôi trong ngày (0 lúc 6:00, 1200 lúc 2:00).
func get_elapsed_minutes() -> float:
	return _minutes


## Tiến độ trong ngày từ 0.0 (6:00) tới 1.0 (2:00), mượt theo từng khung hình.
func get_day_progress() -> float:
	return clampf(_minutes / DAY_LENGTH_MINUTES, 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"day": day,
		"minutes": _minutes,
	}


func from_dict(data: Dictionary) -> void:
	day = maxi(1, int(data.get("day", 1)))
	_minutes = clampf(float(data.get("minutes", 0.0)), 0.0, DAY_LENGTH_MINUTES - SNAP_EPSILON)
	_phase = phase_for_elapsed(_minutes)
	phase_changed.emit(_phase)
	time_ticked.emit(get_hour(), get_minute())


func _clock_minute() -> int:
	return (DAY_START_MINUTE + int(floorf(_minutes))) % CLOCK_MINUTES


func _emit_time_signals() -> void:
	var hour: int = get_hour()
	var minute: int = get_minute()
	time_ticked.emit(hour, minute)
	if minute == 0:
		hour_passed.emit(hour)
	var new_phase: Phase = phase_for_elapsed(_minutes)
	if new_phase != _phase:
		_phase = new_phase
		phase_changed.emit(_phase)


func _snap(value: float) -> float:
	var rounded: float = roundf(value)
	if absf(value - rounded) < SNAP_EPSILON:
		return rounded
	return value
