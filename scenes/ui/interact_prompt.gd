class_name InteractPrompt
extends Node2D
## Nhãn gợi ý phím nổi phía trên vật đang được làm nổi, ví dụ "[E] Hái" hoặc "Cần dao rựa".
## Phím bàn phím hiện trong ô phím; nút chuột hiện bằng hình con chuột (MouseIcon) có nút đang sáng.
## Nội dung do vật tương tác cung cấp qua get_interact_prompt() (xem ResourceNode),
## tên phím đọc từ InputMap nên đổi phím thì nhãn tự đúng theo.

const KEY_ACTION: String = "action"
const KEY_TEXT: String = "text"
const KEY_AVAILABLE: String = "available"
const MOUSE_BUTTON_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: "Chuột trái",
	MOUSE_BUTTON_RIGHT: "Chuột phải",
	MOUSE_BUTTON_MIDDLE: "Chuột giữa",
}

## Thời gian hiện ra và mờ đi (giây).
@export var fade_duration: float = 0.12
## Quãng nhãn trồi lên khi hiện ra (pixel).
@export var rise_distance: float = 6.0
@export var available_color: Color = Color(1.0, 0.96, 0.86)
@export var unavailable_color: Color = Color(0.85, 0.8, 0.74)
## Độ trong của nhãn khi chưa làm được (ví dụ thiếu công cụ).
@export_range(0.0, 1.0, 0.05) var unavailable_alpha: float = 0.8

var _prompt: Dictionary = {}
var _anchor: Vector2 = Vector2.ZERO
var _showing: bool = false
var _tween: Tween

@onready var _box: Control = $Box
@onready var _key_box: Control = $Box/KeyBox
@onready var _key_label: Label = $Box/KeyBox/KeyLabel
@onready var _mouse_icon: MouseIcon = $Box/MouseIcon
@onready var _text_label: Label = $Box/TextLabel


## Nút chuột đầu tiên gán cho action, hoặc MOUSE_BUTTON_NONE nếu action dùng phím bàn phím.
static func action_mouse_button(action: StringName) -> MouseButton:
	if action == &"" or not InputMap.has_action(action):
		return MOUSE_BUTTON_NONE
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			return MOUSE_BUTTON_NONE
		if event is InputEventMouseButton:
			return (event as InputEventMouseButton).button_index
	return MOUSE_BUTTON_NONE


## Tên phím đầu tiên gán cho action, ví dụ "E", "Chuột trái". Rỗng nếu chưa gán.
static func action_key_text(action: StringName) -> String:
	if action == &"" or not InputMap.has_action(action):
		return ""
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			var keycode: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			return OS.get_keycode_string(keycode)
		if event is InputEventMouseButton:
			var button: MouseButton = (event as InputEventMouseButton).button_index
			return MOUSE_BUTTON_NAMES.get(button, "Chuột %d" % button)
	return ""


func _ready() -> void:
	visible = false
	modulate.a = 0.0


func is_showing() -> bool:
	return _showing


func get_shown_text() -> String:
	if not _showing:
		return ""
	var key_text: String = ""
	if _key_box.visible or _mouse_icon.visible:
		key_text = _key_label.text
	return ("[%s] %s" % [key_text, _text_label.text]) if not key_text.is_empty() else _text_label.text


## Hiện nhãn tại anchor (tọa độ thế giới, là đáy giữa của nhãn).
## prompt: { "action": StringName, "text": String, "available": bool }.
func show_prompt(prompt: Dictionary, anchor: Vector2) -> void:
	var moved: bool = not _showing or not anchor.is_equal_approx(_anchor)
	if not moved and prompt == _prompt:
		return
	_prompt = prompt.duplicate()
	_anchor = anchor
	_refresh()
	if not moved:
		return
	_showing = true
	visible = true
	global_position = anchor + Vector2(0.0, rise_distance)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "global_position", anchor, fade_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, fade_duration)


func hide_prompt() -> void:
	if not _showing:
		return
	_showing = false
	_prompt = {}
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, fade_duration)
	_tween.tween_callback(hide)


func _refresh() -> void:
	var available: bool = bool(_prompt.get(KEY_AVAILABLE, true))
	var action: StringName = StringName(_prompt.get(KEY_ACTION, &""))
	var key_text: String = action_key_text(action)
	var mouse_button: MouseButton = action_mouse_button(action)
	_key_label.text = key_text
	_key_box.visible = available and not key_text.is_empty() and mouse_button == MOUSE_BUTTON_NONE
	_mouse_icon.visible = available and mouse_button != MOUSE_BUTTON_NONE
	if _mouse_icon.visible:
		_mouse_icon.button = mouse_button
	_text_label.text = str(_prompt.get(KEY_TEXT, ""))
	_text_label.add_theme_color_override(&"font_color", available_color if available else unavailable_color)
	_box.modulate.a = 1.0 if available else unavailable_alpha
	_box.size = _box.get_combined_minimum_size()
	_box.position = Vector2(-_box.size.x * 0.5, -_box.size.y)
