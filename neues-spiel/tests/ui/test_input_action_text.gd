extends GutTest

# Neu, ohne TS-Vorlage: Der Hinweis unter den Rastern nennt die Taste zum Drehen. In der Referenz
# steht "R" fest im Text (und als `rotateKey` in der Config); hier kommt der Name aus der
# InputMap (Action `rotate_item`, Beschluss 38), damit eine geänderte Belegung im Hinweis
# nicht veraltet. `InputActionText.get_key_text(action)` gibt den Namen der ersten Taste der Action
# zurück, bei einer Action ohne Taste ein Fragezeichen (der Hinweis soll nie leer sein).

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


func test_a_mouse_button_is_named_by_the_engine() -> void:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_RIGHT
	InputMap.add_action(TEST_ACTION)
	InputMap.action_add_event(TEST_ACTION, mouse_event)

	assert_ne(InputActionText.get_key_text(TEST_ACTION), "?")
	assert_ne(InputActionText.get_key_text(TEST_ACTION), "")


func test_an_action_without_an_event_gives_a_question_mark() -> void:
	InputMap.add_action(TEST_ACTION)

	assert_eq(InputActionText.get_key_text(TEST_ACTION), "?")


func test_an_unknown_action_gives_a_question_mark() -> void:
	assert_eq(InputActionText.get_key_text(&"no_such_action"), "?")
