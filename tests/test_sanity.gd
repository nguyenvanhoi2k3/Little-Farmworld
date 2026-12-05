extends GutTest


func test_gut_runs() -> void:
	assert_eq(1 + 1, 2, "GUT chạy được")


func test_event_bus_autoload_exists() -> void:
	var event_bus: Node = get_tree().root.get_node_or_null("EventBus")
	assert_not_null(event_bus, "Autoload EventBus đã được đăng ký")
