class_name StatusList
extends VBoxContainer
## Cột ô trạng thái ở mép trái (Đói, Khát, Kiệt sức, Đau bụng…), dưới các thanh chỉ số.
## Mỗi trạng thái có sẵn một ô (tạo một lần lúc _ready), hiện/ẩn bằng tween khi
## PlayerStats.status_changed. Rê chuột vào ô thì hiện dòng giải thích tác động.

const KEY_NAME: String = "name"
const KEY_DESC: String = "desc"
const KEY_KIND: String = "kind"
const KEY_COLOR: String = "color"
## Trạng thái → chữ (key dịch), giải thích, biểu tượng, màu. Thứ tự ở đây là thứ tự hiện.
var views: Dictionary = {
	PlayerStats.Status.WOUNDED: {
		KEY_NAME: "STATUS_WOUNDED",
		KEY_DESC: "STATUS_WOUNDED_DESC",
		KEY_KIND: StatIcon.Kind.HEART,
		KEY_COLOR: Color(0.92, 0.25, 0.22),
	},
	PlayerStats.Status.HUNGRY: {
		KEY_NAME: "STATUS_HUNGRY",
		KEY_DESC: "STATUS_HUNGRY_DESC",
		KEY_KIND: StatIcon.Kind.RICE_BOWL,
		KEY_COLOR: Color(0.95, 0.55, 0.2),
	},
	PlayerStats.Status.STARVING: {
		KEY_NAME: "STATUS_STARVING",
		KEY_DESC: "STATUS_STARVING_DESC",
		KEY_KIND: StatIcon.Kind.RICE_BOWL,
		KEY_COLOR: Color(0.9, 0.25, 0.2),
	},
	PlayerStats.Status.THIRSTY: {
		KEY_NAME: "STATUS_THIRSTY",
		KEY_DESC: "STATUS_THIRSTY_DESC",
		KEY_KIND: StatIcon.Kind.DROP,
		KEY_COLOR: Color(0.4, 0.72, 1.0),
	},
	PlayerStats.Status.DEHYDRATED: {
		KEY_NAME: "STATUS_DEHYDRATED",
		KEY_DESC: "STATUS_DEHYDRATED_DESC",
		KEY_KIND: StatIcon.Kind.DROP,
		KEY_COLOR: Color(0.9, 0.25, 0.2),
	},
	PlayerStats.Status.EXHAUSTED: {
		KEY_NAME: "STATUS_EXHAUSTED",
		KEY_DESC: "STATUS_EXHAUSTED_DESC",
		KEY_KIND: StatIcon.Kind.LIGHTNING,
		KEY_COLOR: Color(0.6, 0.6, 0.58),
	},
	PlayerStats.Status.SICK: {
		KEY_NAME: "STATUS_SICK",
		KEY_DESC: "STATUS_SICK_DESC",
		KEY_KIND: StatIcon.Kind.RICE_BOWL,
		KEY_COLOR: Color(0.5, 0.78, 0.3),
	},
}

@export var fade_duration: float = 0.25
@export var icon_size: float = 26.0
@export var font_size: int = 18
@export var text_color: Color = Color(1.0, 0.95, 0.84)
@export var entry_color: Color = Color(0.16, 0.12, 0.09, 0.82)
@export var entry_border_color: Color = Color(0.84, 0.66, 0.4)

var _entries: Dictionary[int, Control] = {}
var _tweens: Dictionary[int, Tween] = {}


func _ready() -> void:
	var style: StyleBoxFlat = _make_entry_style()
	for status: int in views:
		var entry: Control = _create_entry(views[status], style)
		add_child(entry)
		_entries[status] = entry
		var active: bool = PlayerStats.has_status(status)
		entry.visible = active
		entry.modulate.a = 1.0 if active else 0.0
	PlayerStats.status_changed.connect(_on_status_changed)


func is_status_shown(status: int) -> bool:
	return _entries.has(status) and _entries[status].visible


func _on_status_changed(status: int, active: bool) -> void:
	if not _entries.has(status):
		return
	var entry: Control = _entries[status]
	if _tweens.has(status) and _tweens[status] != null:
		_tweens[status].kill()
	var tween: Tween = create_tween()
	if active:
		entry.visible = true
		tween.tween_property(entry, "modulate:a", 1.0, fade_duration)
	else:
		tween.tween_property(entry, "modulate:a", 0.0, fade_duration)
		tween.tween_callback(entry.hide)
	_tweens[status] = tween


func _create_entry(view: Dictionary, style: StyleBoxFlat) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.tooltip_text = view[KEY_DESC]
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon: StatIcon = StatIcon.new()
	icon.custom_minimum_size = Vector2.ONE * icon_size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.kind = view[KEY_KIND]
	icon.fill_color = view[KEY_COLOR]
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var label: Label = Label.new()
	label.text = view[KEY_NAME]
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", Color(view[KEY_COLOR]).lerp(text_color, 0.6))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return panel


func _make_entry_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = entry_color
	style.border_color = entry_border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8.0
	style.content_margin_right = 12.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style
