extends GutTest

const THEME: Theme = preload("res://scenes/ui/theme/game_theme.tres")
const INVENTORY_UI_SCENE: PackedScene = preload("res://scenes/ui/inventory_ui.tscn")
const MENU_SCENE: PackedScene = preload("res://scenes/ui/item_action_menu.tscn")
## Chênh lệch độ sáng tối thiểu để nền nút không "biến mất" vào nền khung.
const MIN_CONTRAST: float = 0.04


func _bg(style: StyleBox) -> Color:
	return (style as StyleBoxFlat).bg_color


func _panel_bg(scene: PackedScene, panel_path: String) -> Color:
	var root: Node = scene.instantiate()
	var panel: PanelContainer = root.get_node(panel_path) as PanelContainer
	var color: Color = _bg(panel.get_theme_stylebox(&"panel"))
	root.free()
	return color


func test_button_states_have_game_styles() -> void:
	for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		assert_true(THEME.has_stylebox(style, "Button"), "Theme có kiểu nút '%s'" % style)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		assert_true(THEME.has_color(color, "Button"), "Theme có màu chữ '%s'" % color)


func test_button_backgrounds_stand_out_from_panels() -> void:
	var panels: Array[Color] = [
		_panel_bg(INVENTORY_UI_SCENE, "Slide/Panel"),
		_panel_bg(MENU_SCENE, "Panel"),
	]
	for style: String in ["normal", "hover", "pressed"]:
		var button_bg: Color = _bg(THEME.get_stylebox(style, "Button"))
		for panel_bg: Color in panels:
			assert_gt(
				absf(button_bg.get_luminance() - panel_bg.get_luminance()),
				MIN_CONTRAST,
				"Nền nút '%s' phải khác nền khung %s" % [style, panel_bg]
			)
