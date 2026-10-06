extends GutTest

# Neu, ohne TS-Vorlage: Der Hinweis unter den Rastern nennt die Taste zum Drehen. In der Referenz
# steht "R" fest im Text (und als `rotateKey` in der Config); hier kommt der Name aus der
# InputMap (Action `rotate_item`, Beschluss 38), damit eine geänderte Belegung im Hinweis
# nicht veraltet. `InputActionText.get_key_text(action)` gibt den Namen der ersten Taste der Action
# zurück, bei einer Action ohne Taste ein Fragezeichen (der Hinweis soll nie leer sein).
#
# Phase 7d: Der Hinweistext des Boss-Kampfes nennt Linksklick, Leertaste und Esc (Beschluss 13).
# Die Namen der Engine sind englisch ("Space", "Left Mouse Button", "Escape"); die Übersetzung
# steht an einer Stelle (`GERMAN_NAMES`), und `get_keys_text` fasst mehrere Actions zusammen
# ("WASD").

const TEST_ACTION: StringName = &"test_only_action"


func after_each() -> void:
	if InputMap.has_action(TEST_ACTION):
		InputMap.erase_action(TEST_ACTION)


func _key(keycode: Key) -> InputEventKey:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	return key_event


func test_the_rotate_action_is_the_r_key() -> void:
	assert_eq(InputActionText.get_key_text(&"rotate_item"), "R")


func test_the_name_follows_the_input_map() -> void:
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, _key(KEY_Q))

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "Q")


func test_the_first_key_of_an_action_with_several_is_named() -> void:
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, _key(KEY_F))
	InputMap.action_add_event(TEST_ACTION, _key(KEY_G))

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "F")


func test_a_key_with_a_modifier_names_the_modifier_too() -> void:
	var key_event := _key(KEY_ENTER)
	key_event.alt_pressed = true
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, key_event)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "Alt+Enter")


func test_a_mouse_button_without_a_german_name_is_named_by_the_engine() -> void:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_RIGHT
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, mouse_event)

	assert_ne(InputActionText.get_key_text(TEST_ACTION), "?")
	assert_ne(InputActionText.get_key_text(TEST_ACTION), "")


func test_the_blink_action_is_the_space_bar_in_german() -> void:
	# Hinweistext des Boss-Kampfes (Beschluss 13): Leertaste = Blink.
	assert_eq(InputActionText.get_key_text(&"blink"), "Leertaste")


func test_the_fire_action_is_the_left_click_in_german() -> void:
	# Hinweistext des Boss-Kampfes (Beschluss 13): Linksklick = Feuerball.
	assert_eq(InputActionText.get_key_text(&"fire"), "Linksklick")


func test_the_select_action_is_the_right_click_in_german() -> void:
	assert_eq(InputActionText.get_key_text(&"select_item"), "Rechtsklick")


func test_the_middle_mouse_button_is_named_in_german() -> void:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, mouse_event)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "Mittelklick")


func test_the_cancel_action_is_esc_although_the_engine_binds_it_by_keycode() -> void:
	# `ui_cancel` ist an den Tastencode gebunden (nicht an die physische Taste): Die physische
	# Taste ist "(unset)", der Name kommt dann aus dem Tastencode.
	assert_eq(InputActionText.get_key_text(&"ui_cancel"), "Esc")


func test_a_key_bound_by_keycode_is_named_by_its_keycode() -> void:
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_Q
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, key_event)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "Q")


func test_the_space_bar_with_a_modifier_names_both_in_german() -> void:
	var key_event := _key(KEY_SPACE)
	key_event.ctrl_pressed = true
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, key_event)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "Ctrl+Leertaste")


func test_the_move_actions_are_named_wasd() -> void:
	var move_actions: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]

	assert_eq(InputActionText.get_keys_text(move_actions), "WASD")


func test_keys_with_longer_names_are_separated() -> void:
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, _key(KEY_TAB))
	var actions: Array[StringName] = [&"rotate_item", TEST_ACTION]

	assert_eq(InputActionText.get_keys_text(actions), "R/Tab")


func test_the_arrow_keys_are_named_by_arrows() -> void:
	# Die Karten des Level-up-Overlays wechseln mit `ui_left`/`ui_right` (Pfeiltasten, an den
	# Tastencode gebunden wie `ui_cancel`).
	assert_eq(InputActionText.get_key_text(&"ui_left"), "←")
	assert_eq(InputActionText.get_key_text(&"ui_right"), "→")
	assert_eq(InputActionText.get_key_text(&"ui_up"), "↑")
	assert_eq(InputActionText.get_key_text(&"ui_down"), "↓")


func test_the_accept_action_is_enter() -> void:
	assert_eq(InputActionText.get_key_text(&"ui_accept"), "Enter")


func test_an_action_without_an_event_gives_a_question_mark() -> void:
	InputMap.add_action(TEST_ACTION)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "?")


func test_an_unknown_action_gives_a_question_mark() -> void:
	assert_eq(InputActionText.get_key_text(&"no_such_action"), "?")
