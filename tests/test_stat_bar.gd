extends GutTest

const STEP_SECONDS: float = 0.15


func _make_bar() -> StatBar:
	var bar: StatBar = StatBar.new()
	bar.size = Vector2(200.0, 20.0)
	add_child_autofree(bar)
	bar.set_values(100.0, 100.0, false)
	return bar


func test_ghost_follows_repeated_decreases() -> void:
	var bar: StatBar = _make_bar()
	var value: float = 100.0
	for i: int in 15:
		value -= 1.0
		bar.set_values(value, 100.0)
		await wait_seconds(STEP_SECONDS)
	assert_true(bar.get_ghost_value() < 95.0, "Giảm liên tục thì vệt trắng co theo, không kẹt ở 100")
	await wait_seconds(bar.ghost_fade_duration + 0.1)
	assert_false(bar.is_ghost_visible(), "Dừng giảm thì vệt trắng biến mất")


func test_single_decrease_shows_ghost_then_hides() -> void:
	var bar: StatBar = _make_bar()
	bar.set_values(70.0, 100.0)
	await wait_seconds(0.1)
	assert_true(bar.is_ghost_visible(), "Vừa giảm thì có vệt trắng ở chỗ cũ")
	assert_almost_eq(bar.get_ghost_value(), 100.0, 0.01, "Vệt đứng yên một chút trước khi co")
	await wait_seconds(bar.ghost_delay + bar.ghost_fade_duration)
	assert_false(bar.is_ghost_visible())
