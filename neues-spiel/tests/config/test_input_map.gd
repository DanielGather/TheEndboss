extends GutTest

# Neu, ohne TS-Test: In TheIdle stehen die Tasten als `event.code`-Listen in den Configs
# (`PLAYER_CONFIG.keys`, `BLINK_CONFIG.keys`) und im Code (`Space`, Linksklick, `H`). Hier gibt es
# sie nur als Actions der InputMap in `project.godot` (Regel 3, Phase 7a); der Verhaltenscode
# fragt Actions, nie Tasten. Die Tasten sind physische Tasten (WASD liegt auf jeder Tastatur
# links, wie `event.code` `KeyW` in der Referenz).

const MOVE_ACTIONS: Dictionary[StringName, Array] = {
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
}


func _physical_keycodes_of(action: StringName) -> Array[Key]:
	var keycodes: Array[Key] = []
	for action_event in InputMap.action_get_events(action):
		var key_event := action_event as InputEventKey
		if key_event != null:
			keycodes.append(key_event.physical_keycode)
	return keycodes


func _mouse_buttons_of(action: StringName) -> Array[MouseButton]:
	var buttons: Array[MouseButton] = []
	for action_event in InputMap.action_get_events(action):
		var mouse_event := action_event as InputEventMouseButton
		if mouse_event != null:
			buttons.append(mouse_event.button_index)
	return buttons


func test_every_arena_action_exists() -> void:
	var arena_actions: Array[StringName] = [
		&"move_up",
		&"move_down",
		&"move_left",
		&"move_right",
		&"blink",
		&"fire",
		&"debug_toggle",
		&"ability_secondary",
		&"ability_1",
		&"ability_2",
		&"ability_3",
	]

	for action in arena_actions:
		assert_true(InputMap.has_action(action), "Action %s fehlt in project.godot" % action)


func test_each_move_action_has_its_wasd_key_and_its_arrow_key() -> void:
	for action in MOVE_ACTIONS:
		var expected_keys: Array = MOVE_ACTIONS[action]
		var found_keys := _physical_keycodes_of(action)

		assert_eq(found_keys.size(), 2, "%s hat genau zwei Tasten" % action)
		for expected_key: Key in expected_keys:
			assert_true(
				found_keys.has(expected_key),
				"%s fehlt %s" % [action, OS.get_keycode_string(expected_key)]
			)


func test_blink_is_the_space_bar() -> void:
	assert_eq(_physical_keycodes_of(&"blink"), [KEY_SPACE] as Array[Key])


func test_fire_is_the_left_mouse_button_and_has_no_key() -> void:
	assert_eq(_mouse_buttons_of(&"fire"), [MOUSE_BUTTON_LEFT] as Array[MouseButton])
	assert_eq(_physical_keycodes_of(&"fire"), [] as Array[Key])


func test_the_damage_meter_is_toggled_with_the_t_key() -> void:
	# PRD Damage-Meter E10.
	assert_eq(_physical_keycodes_of(&"toggle_damage_meter"), [KEY_T] as Array[Key])


func test_debug_toggle_is_the_h_key() -> void:
	assert_eq(_physical_keycodes_of(&"debug_toggle"), [KEY_H] as Array[Key])


func test_the_free_ability_slots_are_the_right_mouse_button_and_the_keys_1_2_3() -> void:
	# Neu (Fähigkeitenleiste): Rechtsklick und 1, 2, 3 sind für spätere Fähigkeiten vorbereitet.
	# Die Zifferntasten der Hauptreihe, nicht des Ziffernblocks.
	assert_eq(_mouse_buttons_of(&"ability_secondary"), [MOUSE_BUTTON_RIGHT] as Array[MouseButton])
	assert_eq(_physical_keycodes_of(&"ability_secondary"), [] as Array[Key])
	assert_eq(_physical_keycodes_of(&"ability_1"), [KEY_1] as Array[Key])
	assert_eq(_physical_keycodes_of(&"ability_2"), [KEY_2] as Array[Key])
	assert_eq(_physical_keycodes_of(&"ability_3"), [KEY_3] as Array[Key])


func test_no_key_belongs_to_two_arena_actions() -> void:
	var arena_actions: Array[StringName] = [
		&"move_up",
		&"move_down",
		&"move_left",
		&"move_right",
		&"blink",
		&"debug_toggle",
		&"ability_1",
		&"ability_2",
		&"ability_3",
	]
	var owner_of_key: Dictionary[Key, StringName] = {}

	for action in arena_actions:
		for keycode in _physical_keycodes_of(action):
			assert_false(
				owner_of_key.has(keycode),
				(
					"%s liegt auf %s und %s"
					% [OS.get_keycode_string(keycode), owner_of_key.get(keycode), action]
				)
			)
			owner_of_key[keycode] = action


func test_the_movement_vector_follows_the_move_actions() -> void:
	# Input.get_vector hebt gegenläufige Tasten auf und normalisiert die Diagonale (PLAN 7a). Der
	# Test drückt die Actions selbst und räumt danach auf.
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	var diagonal := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	Input.action_release(&"move_right")
	Input.action_release(&"move_down")

	assert_almost_eq(diagonal.length(), 1.0, 0.0001)
	assert_gt(diagonal.x, 0.0)
	assert_gt(diagonal.y, 0.0)


func test_opposite_move_actions_cancel_each_other() -> void:
	Input.action_press(&"move_left")
	Input.action_press(&"move_right")
	var cancelled := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")

	assert_eq(cancelled, Vector2.ZERO)
