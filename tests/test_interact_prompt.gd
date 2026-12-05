extends GutTest

const PROMPT_SCENE: PackedScene = preload("res://scenes/ui/interact_prompt.tscn")
const NODE_SCENE: PackedScene = preload("res://scenes/objects/resource_node.tscn")
const RESOURCES_DIR: String = "res://data/resources/"
const EXPECTED_VERBS: Dictionary = {
	&"berry_bush": "Hái",
	&"snail_bed": "Bắt ốc",
	&"twig": "Nhặt",
	&"stone": "Nhặt",
	&"bamboo": "Chặt",
	&"palm": "Chặt",
}


func _make_node(id: StringName) -> ResourceNode:
	var node: ResourceNode = NODE_SCENE.instantiate() as ResourceNode
	node.setup(load(RESOURCES_DIR + "%s.tres" % id) as ResourceNodeData, id)
	node.spawn_pickups = false
	return add_child_autofree(node) as ResourceNode


func test_key_text_reads_input_map() -> void:
	assert_eq(InteractPrompt.action_key_text(&"interact"), "E")
	assert_eq(InteractPrompt.action_key_text(&"use_tool"), "Chuột trái")
	assert_eq(InteractPrompt.action_key_text(&"use_item"), "Chuột phải")
	assert_eq(InteractPrompt.action_key_text(&"khong_co_action"), "")
	assert_eq(InteractPrompt.action_key_text(&""), "")


func test_mouse_button_reads_input_map() -> void:
	assert_eq(InteractPrompt.action_mouse_button(&"use_tool"), MOUSE_BUTTON_LEFT)
	assert_eq(InteractPrompt.action_mouse_button(&"use_item"), MOUSE_BUTTON_RIGHT)
	assert_eq(InteractPrompt.action_mouse_button(&"interact"), MOUSE_BUTTON_NONE)
	assert_eq(InteractPrompt.action_mouse_button(&""), MOUSE_BUTTON_NONE)


func test_mouse_action_shows_mouse_icon_not_key_box() -> void:
	var prompt: InteractPrompt = add_child_autofree(PROMPT_SCENE.instantiate()) as InteractPrompt
	var key_box: Control = prompt.get_node("Box/KeyBox") as Control
	var mouse_icon: MouseIcon = prompt.get_node("Box/MouseIcon") as MouseIcon
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"use_tool",
		InteractPrompt.KEY_TEXT: "Chặt",
		InteractPrompt.KEY_AVAILABLE: true,
	}, Vector2.ZERO)
	assert_true(mouse_icon.visible, "Nút chuột hiện bằng hình con chuột")
	assert_false(key_box.visible, "Không hiện chữ 'Chuột trái'")
	assert_eq(mouse_icon.button, MOUSE_BUTTON_LEFT)
	assert_eq(prompt.get_shown_text(), "[Chuột trái] Chặt")
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"interact",
		InteractPrompt.KEY_TEXT: "Hái",
		InteractPrompt.KEY_AVAILABLE: true,
	}, Vector2.ZERO)
	assert_false(mouse_icon.visible)
	assert_true(key_box.visible)


func test_mouse_icon_pulses_only_while_shown() -> void:
	var prompt: InteractPrompt = add_child_autofree(PROMPT_SCENE.instantiate()) as InteractPrompt
	var mouse_icon: MouseIcon = prompt.get_node("Box/MouseIcon") as MouseIcon
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"use_tool",
		InteractPrompt.KEY_TEXT: "Chặt",
		InteractPrompt.KEY_AVAILABLE: true,
	}, Vector2.ZERO)
	assert_true(mouse_icon.is_pulsing(), "Đang hiện thì nhấp nháy")
	prompt.hide_prompt()
	await wait_seconds(prompt.fade_duration + 0.1)
	assert_false(mouse_icon.is_pulsing(), "Ẩn nhãn thì tắt _process của icon chuột")
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"interact",
		InteractPrompt.KEY_TEXT: "Hái",
		InteractPrompt.KEY_AVAILABLE: true,
	}, Vector2.ZERO)
	assert_false(mouse_icon.is_pulsing(), "Nhãn phím E thì icon chuột ẩn, không chạy")


func test_every_resource_has_verb_and_prompt_height() -> void:
	for id: StringName in EXPECTED_VERBS:
		var data: ResourceNodeData = load(RESOURCES_DIR + "%s.tres" % id) as ResourceNodeData
		assert_eq(data.action_verb, EXPECTED_VERBS[id], "%s: chữ hành động" % id)
		assert_gt(data.prompt_height, data.hit_height, "%s: nhãn nằm trên điểm đánh" % id)


func test_hand_resource_prompts_interact_key() -> void:
	var bush: ResourceNode = _make_node(&"berry_bush")
	var prompt: Dictionary = bush.get_interact_prompt(null)
	assert_eq(prompt[InteractPrompt.KEY_ACTION], &"interact")
	assert_eq(prompt[InteractPrompt.KEY_TEXT], "Hái")
	assert_true(prompt[InteractPrompt.KEY_AVAILABLE])
	var with_machete: Dictionary = bush.get_interact_prompt(ItemDB.get_item(&"machete"))
	assert_eq(with_machete, prompt, "Cầm dao rựa vẫn hái bụi bằng E")


func test_machete_resource_prompt_depends_on_held_item() -> void:
	var bamboo: ResourceNode = _make_node(&"bamboo")
	var held: Dictionary = bamboo.get_interact_prompt(ItemDB.get_item(&"machete"))
	assert_eq(held[InteractPrompt.KEY_ACTION], &"use_tool")
	assert_eq(held[InteractPrompt.KEY_TEXT], "Chặt")
	assert_true(held[InteractPrompt.KEY_AVAILABLE])
	var empty_hand: Dictionary = bamboo.get_interact_prompt(null)
	assert_eq(empty_hand[InteractPrompt.KEY_TEXT], "Cần dao rựa")
	assert_false(empty_hand[InteractPrompt.KEY_AVAILABLE])
	var wrong_item: Dictionary = bamboo.get_interact_prompt(ItemDB.get_item(&"coconut_ladle"))
	assert_eq(wrong_item, empty_hand)


func test_prompt_position_is_above_node() -> void:
	var palm: ResourceNode = _make_node(&"palm")
	palm.global_position = Vector2(300.0, 200.0)
	assert_eq(palm.get_prompt_position(), Vector2(300.0, 200.0 - palm.data.prompt_height))


func test_show_and_hide_prompt() -> void:
	var prompt: InteractPrompt = add_child_autofree(PROMPT_SCENE.instantiate()) as InteractPrompt
	assert_false(prompt.is_showing())
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"interact",
		InteractPrompt.KEY_TEXT: "Hái",
		InteractPrompt.KEY_AVAILABLE: true,
	}, Vector2(50.0, 80.0))
	assert_true(prompt.is_showing())
	assert_true(prompt.visible)
	assert_eq(prompt.get_shown_text(), "[E] Hái")
	prompt.show_prompt({
		InteractPrompt.KEY_ACTION: &"",
		InteractPrompt.KEY_TEXT: "Cần dao rựa",
		InteractPrompt.KEY_AVAILABLE: false,
	}, Vector2(50.0, 80.0))
	assert_eq(prompt.get_shown_text(), "Cần dao rựa", "Thiếu công cụ thì không hiện ô phím")
	prompt.hide_prompt()
	assert_false(prompt.is_showing())
	assert_eq(prompt.get_shown_text(), "")
