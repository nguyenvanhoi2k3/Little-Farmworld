class_name StructurePlacer
extends Node2D
## Chế độ đặt công trình (con của Player). Bật khi ô đang chọn ở hotbar là item đặt xuống được
## (có StructureData, xem StructureDB.for_item): hiện hình xem trước mờ bám lưới, xanh nếu đặt được,
## đỏ kèm chữ lý do nếu không. Ô đặt là ô trước mặt nhân vật; dùng chuột thì theo ô dưới con trỏ
## nhưng chỉ trong place_range_cells ô quanh nhân vật.
## use_tool (chuột trái) để đặt; đổi ô hotbar hoặc pause (Esc) thì thoát. Thoát bằng Esc rồi
## bấm use_tool lần nữa (vẫn cầm món đó) thì vào lại.
## Kiểm tra hợp lệ (có truy vấn vật lý) chỉ chạy khi ô đổi, cộng một lần mỗi recheck_interval giây.

## Bán kính đặt bằng chuột quanh nhân vật (số ô).
@export_range(1, 10, 1) var place_range_cells: int = 3
## Bao lâu kiểm tra lại một lần khi ô không đổi (người chơi có thể bước vào ô đó), giây.
@export var recheck_interval: float = 0.25
@export var valid_color: Color = Color(0.55, 1.0, 0.55, 0.62)
@export var invalid_color: Color = Color(1.0, 0.42, 0.38, 0.62)
## Độ đậm của nền ô dưới hình xem trước.
@export_range(0.0, 1.0, 0.01) var cell_fill_alpha: float = 0.16
@export var cell_outline_width: float = 2.0
@export var reason_font_size: int = 16
@export var reason_color: Color = Color(1.0, 0.9, 0.86)
## Khoảng từ mép dưới vùng đặt tới chữ lý do (pixel).
@export var reason_gap: float = 6.0

var _player: Player
var _data: StructureData
var _ghost: StructureNode
var _ghosts: Dictionary[StringName, StructureNode] = {}
var _anchor: Vector2i = Vector2i.ZERO
var _has_anchor: bool = false
var _check: PlaceCheck
var _recheck_left: float = 0.0
var _use_mouse: bool = false
var _dismissed: bool = false
var _reason_label: Label
var _fill_color: Color = Color.WHITE
var _outline_color: Color = Color.WHITE


## Ô neo khi đặt data ngay trước mặt (feet: chân nhân vật, facing: hướng nhìn).
## Công trình nằm trọn phía trước, căn giữa theo chiều ngang hướng nhìn.
static func front_anchor(data: StructureData, feet: Vector2, facing: Vector2) -> Vector2i:
	var player_cell: Vector2i = Structures.world_to_cell(feet)
	var step: Vector2i = Vector2i(roundi(facing.x), roundi(facing.y))
	if step == Vector2i.ZERO:
		step = Vector2i.DOWN
	var front: Vector2i = player_cell + step
	return Vector2i(
		_axis_anchor(front.x, step.x, data.footprint.x),
		_axis_anchor(front.y, step.y, data.footprint.y)
	)


## Ô neo khi đặt data theo chuột: tâm công trình gần con trỏ nhất, nhưng không xa quá
## range_cells ô tính từ ô nhân vật đứng.
static func mouse_anchor(data: StructureData, mouse: Vector2, feet: Vector2, range_cells: int) -> Vector2i:
	var player_center: Vector2 = Vector2(Structures.world_to_cell(feet)) + Vector2(0.5, 0.5)
	var reach: Vector2 = Vector2.ONE * range_cells
	var center: Vector2 = (mouse / Structures.CELL_SIZE).clamp(player_center - reach, player_center + reach)
	var anchor: Vector2 = center - Vector2(data.footprint) * 0.5
	return Vector2i(roundi(anchor.x), roundi(anchor.y))


static func _axis_anchor(front: int, direction: int, size: int) -> int:
	if direction < 0:
		return front - (size - 1)
	if direction > 0:
		return front
	@warning_ignore("integer_division")
	return front - (size - 1) / 2


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = get_parent() as Player
	_reason_label = Label.new()
	_reason_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reason_label.add_theme_font_size_override(&"font_size", reason_font_size)
	_reason_label.add_theme_color_override(&"font_color", reason_color)
	_reason_label.add_theme_color_override(&"font_outline_color", Color(0.15, 0.06, 0.04))
	_reason_label.add_theme_constant_override(&"outline_size", 5)
	_reason_label.z_index = 1
	_reason_label.visible = false
	add_child(_reason_label)
	visible = false
	set_physics_process(false)
	Inventory.selected_changed.connect(_on_selected_changed)
	Inventory.inventory_changed.connect(refresh_mode)
	refresh_mode()


func _exit_tree() -> void:
	if _data != null and Structures.get_placement_data() == _data:
		Structures.set_placement_mode(null)


func _physics_process(delta: float) -> void:
	var hidden: bool = _player != null and _player.is_menu_open()
	visible = not hidden
	if hidden:
		return
	_recheck_left -= delta
	_update_target(_recheck_left <= 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event is InputEventMouseMotion:
		_use_mouse = true
		return
	if _player != null and _player.is_menu_open():
		return
	if event.is_action_pressed(&"use_tool"):
		try_place()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"pause"):
		cancel()
		get_viewport().set_input_as_handled()
	elif _is_move_event(event):
		_use_mouse = false


func _draw() -> void:
	if _data == null:
		return
	var cell: Vector2 = Vector2.ONE * Structures.CELL_SIZE
	var origin: Vector2 = -Vector2(_data.footprint) * cell * 0.5
	for y: int in _data.footprint.y:
		for x: int in _data.footprint.x:
			var rect: Rect2 = Rect2(origin + Vector2(x, y) * cell, cell)
			draw_rect(rect, _fill_color)
			draw_rect(rect.grow(-cell_outline_width * 0.5), _outline_color, false, cell_outline_width)


func is_active() -> bool:
	return _data != null


func get_data() -> StructureData:
	return _data


## Ô neo đang xem trước (góc trên trái của vùng công trình).
func get_anchor() -> Vector2i:
	return _anchor


## Kết quả kiểm tra lần gần nhất (null nếu không ở chế độ đặt).
func get_check() -> PlaceCheck:
	return _check


func get_ghost() -> StructureNode:
	return _ghost


func is_using_mouse() -> bool:
	return _use_mouse


func set_use_mouse(enabled: bool) -> void:
	_use_mouse = enabled
	if is_active():
		_update_target(true)


## Bật/tắt chế độ đặt theo món đang chọn ở hotbar.
func refresh_mode() -> void:
	var data: StructureData = null
	if not _dismissed:
		data = StructureDB.for_item(Inventory.get_selected_item())
	_set_data(data)


## Thoát chế độ đặt (Esc). Đổi ô hotbar hoặc resume() thì bật lại.
func cancel() -> void:
	if not is_active():
		return
	_dismissed = true
	_set_data(null)


## Vào lại chế độ đặt sau khi đã thoát bằng Esc (nếu vẫn cầm món đặt được). Trả true nếu đã bật.
func resume() -> bool:
	_dismissed = false
	refresh_mode()
	return is_active()


## Đặt công trình ở ô đang xem trước: kiểm tra lại, Structures.place(), trừ 1 món ở ô hotbar.
## Không đặt được thì báo lý do và không trừ gì.
func try_place() -> bool:
	if not is_active():
		return false
	_update_target(true)
	if not _check.ok:
		AudioManager.play_sfx(&"place_denied", global_position)
		if _player != null:
			_player.show_notice(tr(_check.get_reason_key()))
		return false
	var slot: int = Inventory.selected_hotbar_index
	var data: StructureData = _data
	if Inventory.get_slot_item(slot) != data.item or not Structures.place(data, _anchor):
		return false
	Inventory.remove_from_slot(slot, 1)
	if is_active():
		_update_target(true)
	return true


func _on_selected_changed(_index: int) -> void:
	_dismissed = false
	refresh_mode()


func _set_data(data: StructureData) -> void:
	if data == _data:
		return
	if _ghost != null:
		_ghost.visible = false
	_data = data
	_has_anchor = false
	_check = null
	if data == null:
		_ghost = null
		visible = false
		_reason_label.visible = false
		set_physics_process(false)
		Structures.set_placement_mode(null)
		queue_redraw()
		return
	_ghost = _get_ghost(data)
	_ghost.visible = true
	visible = _player == null or not _player.is_menu_open()
	set_physics_process(true)
	Structures.set_placement_mode(data)
	_update_target(true)


## Hình xem trước của data: tạo một lần cho mỗi loại rồi giữ lại dùng tiếp.
func _get_ghost(data: StructureData) -> StructureNode:
	var ghost: StructureNode = _ghosts.get(data.id) as StructureNode
	if ghost != null and is_instance_valid(ghost):
		return ghost
	ghost = data.scene.instantiate() as StructureNode
	ghost.setup_preview(data)
	ghost.name = "Preview_%s" % data.id
	add_child(ghost)
	_ghosts[data.id] = ghost
	return ghost


## Tính ô neo; ô đổi (hoặc force) thì kiểm tra lại và vẽ lại.
func _update_target(force: bool) -> void:
	if _data == null:
		return
	var anchor: Vector2i = _compute_anchor()
	var moved: bool = not _has_anchor or anchor != _anchor
	if not moved and not force:
		return
	_recheck_left = recheck_interval
	_anchor = anchor
	_has_anchor = true
	var check: PlaceCheck = Structures.can_place(_data, anchor)
	var changed: bool = moved or _check == null or check.reason != _check.reason
	_check = check
	if changed:
		_refresh_visual()


func _compute_anchor() -> Vector2i:
	if _player == null:
		return _anchor
	if _use_mouse and is_inside_tree():
		return mouse_anchor(_data, get_global_mouse_position(), _player.global_position, place_range_cells)
	return front_anchor(_data, _player.global_position, _player.facing)


func _refresh_visual() -> void:
	global_position = Structures.footprint_center(_data, _anchor)
	var color: Color = valid_color if _check.ok else invalid_color
	_ghost.modulate = color
	_fill_color = Color(color.r, color.g, color.b, cell_fill_alpha)
	_outline_color = Color(color.r, color.g, color.b, minf(color.a + 0.2, 1.0))
	_reason_label.visible = not _check.ok
	if not _check.ok:
		_reason_label.text = tr(_check.get_reason_key())
		_reason_label.reset_size()
		var half_height: float = _data.footprint.y * Structures.CELL_SIZE * 0.5
		_reason_label.position = Vector2(-_reason_label.size.x * 0.5, half_height + reason_gap)
	queue_redraw()


func _is_move_event(event: InputEvent) -> bool:
	return event.is_action_pressed(&"move_up") \
		or event.is_action_pressed(&"move_down") \
		or event.is_action_pressed(&"move_left") \
		or event.is_action_pressed(&"move_right")
