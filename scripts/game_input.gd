extends Node

func _enter_tree() -> void:
	_register_actions()


func _register_actions() -> void:
	_add_key_action("move_forward", [KEY_W, KEY_UP])
	_add_key_action("move_backward", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("jump", [KEY_SPACE])
	_add_key_action("sprint", [KEY_SHIFT])
	_add_key_action("interact", [KEY_E])
	_add_key_action("use_item", [KEY_F], [MOUSE_BUTTON_LEFT])
	_add_key_action("drop_item", [KEY_G])
	_add_key_action("toggle_camera", [KEY_C, KEY_V])
	_add_key_action("reset_car", [KEY_R])
	_add_key_action("toggle_help", [KEY_H, KEY_TAB])


func _add_key_action(action_name: String, keys: Array, mouse_buttons: Array = []) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)
	for btn in mouse_buttons:
		var mev := InputEventMouseButton.new()
		mev.button_index = btn
		if not InputMap.action_has_event(action_name, mev):
			InputMap.action_add_event(action_name, mev)
