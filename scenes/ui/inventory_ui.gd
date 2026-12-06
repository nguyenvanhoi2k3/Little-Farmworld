class_name InventoryUI
extends Control
## Màn hình túi đồ (phím Tab): lưới 20 ô túi và 10 ô hotbar bên dưới.
## Kéo thả để sắp xếp. Khi mở: dừng đồng hồ, nhân vật không đi được.
## Đóng bằng Tab, Esc hoặc nút X ở góc phải.

const SLOT_SCENE: PackedScene = preload("res://scenes/ui/item_slot.tscn")
## Kiểu con trỏ Godot dùng trong lúc kéo thả (thả được / không thả được / đang kéo).
const DRAG_CURSOR_SHAPES: Array[Input.CursorShape] = [
	Input.CURSOR_CAN_DROP,
	Input.CURSOR_FORBIDDEN,
	Input.CURSOR_DRAG,
]

@export var anim_duration: float = 0.15
@export var slide_distance: float = 24.0
## Con trỏ bàn tay đang nắm khi kéo ô đồ. Để trống thì dùng con trỏ hệ thống.
@export var drag_cursor: Texture2D = preload("res://art/placeholder/cursors/hand_grab.png")
## Điểm nhấn của con trỏ kéo (pixel tính từ góc trên trái ảnh).
@export var drag_cursor_hotspot: Vector2 = Vector2(16.0, 13.0)

var _slots: Array[ItemSlotUI] = []
var _tween: Tween
var _open: bool = false

@onready var _slide: Control = %Slide
@onready var _bag_grid: GridContainer = %BagGrid
@onready var _hotbar_row: GridContainer = %HotbarRow
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	modulate.a = 0.0
	_apply_drag_cursor()
	for index: int in range(Inventory.HOTBAR_SIZE, Inventory.SLOT_COUNT):
		_slots.append(_create_slot(_bag_grid, index, ""))
	for index: int in Inventory.HOTBAR_SIZE:
		_slots.append(_create_slot(_hotbar_row, index, str((index + 1) % 10)))
	Inventory.inventory_changed.connect(_refresh)
	Inventory.selected_changed.connect(_on_selected_changed)
	_close_button.pressed.connect(close)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		toggle()
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func _apply_drag_cursor() -> void:
	if drag_cursor == null:
		return
	for shape: Input.CursorShape in DRAG_CURSOR_SHAPES:
		Input.set_custom_mouse_cursor(drag_cursor, shape, drag_cursor_hotspot)


func _exit_tree() -> void:
	if drag_cursor == null:
		return
	for shape: Input.CursorShape in DRAG_CURSOR_SHAPES:
		Input.set_custom_mouse_cursor(null, shape)


func is_open() -> bool:
	return _open


func toggle() -> void:
	if _open:
		close()
	else:
		open()


func open() -> void:
	if _open:
		return
	_open = true
	_refresh()
	visible = true
	Inventory.set_bag_open(true)
	GameClock.pause()
	AudioManager.play_sfx(&"bag_open")
	_animate(1.0, 0.0, false)


func close() -> void:
	if not _open:
		return
	_open = false
	Inventory.set_bag_open(false)
	GameClock.resume()
	AudioManager.play_sfx(&"bag_close")
	_animate(0.0, slide_distance, true)


func _animate(alpha: float, offset_y: float, hide_after: bool) -> void:
	if _tween != null:
		_tween.kill()
	if not hide_after:
		modulate.a = 0.0
		_slide.position.y = slide_distance
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", alpha, anim_duration)
	_tween.tween_property(_slide, "position:y", offset_y, anim_duration)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if hide_after:
		_tween.chain().tween_callback(hide)


func _create_slot(parent: Control, index: int, key_hint: String) -> ItemSlotUI:
	var slot: ItemSlotUI = SLOT_SCENE.instantiate() as ItemSlotUI
	parent.add_child(slot)
	slot.setup(index, true, key_hint)
	return slot


func _refresh() -> void:
	for slot: ItemSlotUI in _slots:
		slot.refresh()
	_on_selected_changed(Inventory.selected_hotbar_index)


func _on_selected_changed(_index: int) -> void:
	for slot: ItemSlotUI in _slots:
		var is_hotbar: bool = slot.slot_index < Inventory.HOTBAR_SIZE
		slot.set_selected(is_hotbar and slot.slot_index == Inventory.selected_hotbar_index, false)
