extends GutTest

# Neu, ohne TS-Vorlage (Beschlüsse 38 und 39, Regel 3: Eingaben nur über InputMap-Actions). Die
# Referenz fragt die Taste `GRID_ROTATION_UI.rotateKey` ("r") und den Mausknopf (`onContextMenu`)
# fest im Code ab. Hier gibt es zwei Actions in `project.godot`: `rotate_item` (Taste R, dreht ein
# Item während des Ziehens) und `select_item` (rechte Maustaste, wählt ein Item für das
# Verbessern). Der Verhaltenscode kennt nur die Action; die Tests prüfen, dass die Belegung stimmt.


func _key_event(keycode: Key) -> InputEventKey:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	key_event.pressed = true
	return key_event


func _mouse_event(button_index: MouseButton) -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = button_index
	mouse_event.pressed = true
	return mouse_event


func test_rotate_item_is_an_input_action() -> void:
	assert_true(InputMap.has_action("rotate_item"))


func test_the_r_key_rotates_the_item() -> void:
	assert_true(_key_event(KEY_R).is_action("rotate_item"))


func test_rotate_item_has_no_other_key() -> void:
	assert_eq(InputMap.action_get_events("rotate_item").size(), 1)


func test_other_keys_do_not_rotate_the_item() -> void:
	assert_false(_key_event(KEY_E).is_action("rotate_item"))
	assert_false(_key_event(KEY_SPACE).is_action("rotate_item"))


func test_a_mouse_button_does_not_rotate_the_item() -> void:
	assert_false(_mouse_event(MOUSE_BUTTON_RIGHT).is_action("rotate_item"))


func test_select_item_is_an_input_action() -> void:
	assert_true(InputMap.has_action("select_item"))


func test_the_right_mouse_button_selects_the_item() -> void:
	assert_true(_mouse_event(MOUSE_BUTTON_RIGHT).is_action("select_item"))


func test_the_left_mouse_button_does_not_select_the_item() -> void:
	# Links ist das Ziehen (Godots Drag & Drop), nicht das Wählen.
	assert_false(_mouse_event(MOUSE_BUTTON_LEFT).is_action("select_item"))


func test_select_item_has_no_other_input() -> void:
	assert_eq(InputMap.action_get_events("select_item").size(), 1)


func test_mirror_item_is_an_input_action_on_the_f_key() -> void:
	assert_true(InputMap.has_action("mirror_item"))
	assert_true(_key_event(KEY_F).is_action("mirror_item"))
	assert_eq(InputMap.action_get_events("mirror_item").size(), 1)


func test_the_rotate_key_does_not_mirror() -> void:
	assert_false(_key_event(KEY_R).is_action("mirror_item"))
