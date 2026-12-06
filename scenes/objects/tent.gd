class_name Tent
extends StructureNode
## Lều lá: mái chữ A lợp lá cọ, cửa tối ở giữa, mép lá đung đưa rất nhẹ (tween chậm, chỉ chạy
## khi lều ở trên màn hình). Va chạm chừa khe cửa để đứng sát; tương tác ở phía cửa để ngủ.

## Góc đung đưa của mép lá (độ).
@export_range(0.0, 5.0, 0.1) var sway_degrees: float = 1.2
## Thời gian một nhịp đung đưa qua lại (giây).
@export var sway_period: float = 3.8

var _sway_tween: Tween
var _prompt_sleep: Dictionary = {}

@onready var _fringe: Node2D = $Visual/Fringe


func _ready() -> void:
	_prompt_sleep = _make_prompt(&"interact", _with_dismantle_hint(tr("ACTION_SLEEP")), true)
	super._ready()


func get_interact_prompt(_held_item: ItemData) -> Dictionary:
	return _prompt_sleep


func interact(player: Player) -> void:
	Structures.use_tent(uid)
	AudioManager.play_sfx(&"tent_rustle", global_position)
	# TODO(việc 1.9): ngủ qua đêm (tua tới sáng, hồi thể lực) thay cho thông báo tạm này.
	player.show_notice(tr("NOTICE_NOT_SLEEPY"))


func is_swaying() -> bool:
	return _sway_tween != null and _sway_tween.is_running()


func _on_screen_changed(visible_now: bool) -> void:
	if not visible_now:
		if _sway_tween != null:
			_sway_tween.pause()
		return
	if _sway_tween == null:
		_start_sway()
	else:
		_sway_tween.play()


func _start_sway() -> void:
	if sway_degrees <= 0.0 or sway_period <= 0.0:
		return
	var angle: float = deg_to_rad(sway_degrees)
	var half: float = sway_period * 0.5
	_sway_tween = create_tween().set_loops()
	_sway_tween.tween_property(_fringe, "skew", angle, half)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_sway_tween.tween_property(_fringe, "skew", -angle, half)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
