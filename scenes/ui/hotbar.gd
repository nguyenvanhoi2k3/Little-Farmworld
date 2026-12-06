class_name HotbarUI
extends VBoxContainer
## Thanh công cụ 10 ô ở dưới giữa màn hình.
## Phím 1–0, con lăn chuột hoặc bấm vào ô để chọn; tên item hiện rồi mờ dần khi đổi ô.

const SLOT_SCENE: PackedScene = preload("res://scenes/ui/item_slot.tscn")

## Thời gian giữ tên item trước khi mờ (giây). Tổng hiện tên = hold + fade.
@export var name_hold_time: float = 0.9
@export var name_fade_time: float = 0.6

var _slots: Array[ItemSlotUI] = []
var _name_tween: Tween

@onready var _name_label: Label = %NameLabel
@onready var _slot_row: HBoxContainer = %Slots


func _ready() -> void:
	for index: int in Inventory.HOTBAR_SIZE:
		var slot: ItemSlotUI = SLOT_SCENE.instantiate() as ItemSlotUI
		_slot_row.add_child(slot)
		slot.setup(index, false, str((index + 1) % 10), true)
		slot.clicked.connect(Inventory.select_hotbar)
		_slots.append(slot)
	Inventory.inventory_changed.connect(_refresh)
	Inventory.selected_changed.connect(_on_selected_changed)
	_name_label.modulate.a = 0.0
	_refresh()
	_update_selection(false)


func _unhandled_input(event: InputEvent) -> void:
	for index: int in Inventory.HOTBAR_SIZE:
		if event.is_action_pressed(StringName("hotbar_%d" % ((index + 1) % 10))):
			Inventory.select_hotbar(index)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"hotbar_next"):
		Inventory.select_next(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"hotbar_prev"):
		Inventory.select_next(-1)
		get_viewport().set_input_as_handled()


func get_name_text() -> String:
	return _name_label.text


func _refresh() -> void:
	for slot: ItemSlotUI in _slots:
		slot.refresh()


func _on_selected_changed(_index: int) -> void:
	AudioManager.play_sfx(&"hotbar_select")
	_update_selection(true)
	_show_selected_name()


func _update_selection(animate: bool) -> void:
	for slot: ItemSlotUI in _slots:
		slot.set_selected(slot.slot_index == Inventory.selected_hotbar_index, animate)


func _show_selected_name() -> void:
	if _name_tween != null:
		_name_tween.kill()
	var item: ItemData = Inventory.get_selected_item()
	if item == null:
		_name_label.modulate.a = 0.0
		return
	_name_label.text = item.display_name
	_name_label.modulate.a = 1.0
	_name_tween = create_tween()
	_name_tween.tween_interval(name_hold_time)
	_name_tween.tween_property(_name_label, "modulate:a", 0.0, name_fade_time)
