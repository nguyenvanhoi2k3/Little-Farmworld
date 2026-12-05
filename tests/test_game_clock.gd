extends GutTest

const GAME_CLOCK_SCRIPT: GDScript = preload("res://autoload/game_clock.gd")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const RIVERBANK_SCENE: PackedScene = preload("res://scenes/world/riverbank.tscn")

var _clock: Node


func before_each() -> void:
	_clock = autofree(GAME_CLOCK_SCRIPT.new())


func _advance_minutes(minutes: float) -> void:
	_clock.advance(minutes * _clock.seconds_per_game_minute)


func test_starts_at_six_on_day_one() -> void:
	assert_eq(_clock.day, 1)
	assert_eq(_clock.get_time_text(), "6:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.DAWN)


func test_time_after_simulated_seconds() -> void:
	_clock.advance(28.0)
	assert_eq(_clock.get_time_text(), "6:40", "28 giây thật = 40 phút game (0,7 giây/phút)")
	_clock.advance(0.7 * 25.0)
	assert_eq(_clock.get_time_text(), "7:00", "65 phút làm tròn xuống 7:00")


func test_many_small_frames_add_up() -> void:
	for i: int in 600:
		_clock.advance(0.07)
	assert_eq(_clock.get_time_text(), "7:00", "600 khung × 0,07 giây = 60 phút")


func test_time_ticked_every_ten_game_minutes() -> void:
	watch_signals(_clock)
	_advance_minutes(60.0)
	assert_signal_emit_count(_clock, "time_ticked", 6)
	assert_signal_emitted_with_parameters(_clock, "time_ticked", [7, 0])
	assert_signal_emit_count(_clock, "hour_passed", 1)
	assert_signal_emitted_with_parameters(_clock, "hour_passed", [7])


func test_no_tick_before_ten_minutes() -> void:
	watch_signals(_clock)
	_advance_minutes(9.5)
	assert_signal_not_emitted(_clock, "time_ticked")


func test_two_am_ends_day_and_starts_next_morning() -> void:
	watch_signals(_clock)
	_advance_minutes(1200.0)
	assert_signal_emitted_with_parameters(_clock, "day_ended", [1])
	assert_signal_emitted_with_parameters(_clock, "day_started", [2])
	assert_eq(_clock.day, 2)
	assert_eq(_clock.get_time_text(), "6:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.DAWN)


func test_skip_to_morning_emits_end_then_start() -> void:
	var order: Array[String] = []
	_clock.day_ended.connect(func(_day: int) -> void: order.append("ended"))
	_clock.day_started.connect(func(_day: int) -> void: order.append("started"))
	_advance_minutes(300.0)
	_clock.skip_to_morning()
	assert_eq(order, ["ended", "started"] as Array[String])
	assert_eq(_clock.day, 2)
	assert_eq(_clock.get_time_text(), "6:00")


func test_pause_stops_time() -> void:
	_clock.pause()
	assert_true(_clock.is_paused())
	_advance_minutes(120.0)
	assert_eq(_clock.get_time_text(), "6:00")
	_clock.resume()
	_advance_minutes(30.0)
	assert_eq(_clock.get_time_text(), "6:30")


func test_phase_at_key_times() -> void:
	assert_eq(_clock.get_phase(), GameClock.Phase.DAWN, "6:00")
	_advance_minutes(119.0)
	assert_eq(_clock.get_phase(), GameClock.Phase.DAWN, "7:59")
	_advance_minutes(1.0)
	assert_eq(_clock.get_time_text(), "8:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.DAY, "8:00")
	_advance_minutes(540.0)
	assert_eq(_clock.get_time_text(), "17:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.DUSK, "17:00")
	_advance_minutes(180.0)
	assert_eq(_clock.get_time_text(), "20:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.NIGHT, "20:00")
	_advance_minutes(300.0)
	assert_eq(_clock.get_time_text(), "1:00")
	assert_eq(_clock.get_phase(), GameClock.Phase.NIGHT, "1:00 vẫn là đêm")


func test_phase_changed_emitted_on_each_boundary() -> void:
	watch_signals(_clock)
	_advance_minutes(840.0)
	assert_signal_emit_count(_clock, "phase_changed", 3)
	assert_signal_emitted_with_parameters(_clock, "phase_changed", [GameClock.Phase.NIGHT])


func test_fast_forward_multiplies_time() -> void:
	watch_signals(_clock)
	_clock.toggle_fast_forward()
	assert_true(_clock.is_fast_forward())
	assert_signal_emitted_with_parameters(_clock, "time_scale_changed", [10.0])
	_clock._process(0.7)
	assert_eq(_clock.get_time_text(), "6:10", "0,7 giây thật ở x10 = 10 phút game")
	_clock.toggle_fast_forward()
	assert_false(_clock.is_fast_forward())


func test_save_and_load_roundtrip() -> void:
	_advance_minutes(455.0)
	_clock.day = 3
	var saved: Dictionary = _clock.to_dict()
	var other: Node = autofree(GAME_CLOCK_SCRIPT.new())
	other.from_dict(saved)
	assert_eq(other.day, 3)
	assert_eq(other.get_time_text(), "13:30")
	assert_eq(other.get_phase(), GameClock.Phase.DAY)


func test_day_night_gradient_colors() -> void:
	var world: Riverbank = add_child_autofree(RIVERBANK_SCENE.instantiate()) as Riverbank
	var day_night: DayNightModulate = world.get_node("DayNight") as DayNightModulate
	assert_not_null(day_night.gradient)
	assert_eq(day_night.color_at(0.1), Color.WHITE, "8:00 trắng")
	var night: Color = day_night.color_at(0.75)
	assert_lt(night.get_luminance(), 0.6, "21:00 tối")
	assert_gt(night.get_luminance(), 0.3, "21:00 vẫn nhìn rõ")


func test_hud_shows_clock() -> void:
	var hud: Hud = add_child_autofree(HUD_SCENE.instantiate()) as Hud
	assert_eq(hud.get_time_text(), GameClock.get_time_text())
	assert_eq(hud.get_day_text(), "Ngày %d" % GameClock.day)
	assert_eq(hud.is_moon_shown(), GameClock.get_phase() == GameClock.Phase.NIGHT)
