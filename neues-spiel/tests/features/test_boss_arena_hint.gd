extends ArenaEncounterTestCase

# Portiert aus `BossMinigamePanel.tsx` und `BossArenaScreen.tsx` (TheIdle), Beschluss 13: Die
# Referenz sagt "WASD zum Bewegen, Maus zum Zielen, Linksklick oder Leertaste zum Werfen" und hat
# einen Bildschirm-Knopf, der `throwFireball()` auslöst. Im Code feuert aber nur der Linksklick
# (gehalten: Dauerfeuer), die Leertaste ist Blink. Hier steht der Hinweis im Kampf (unten am
# Bildschirm, in einer eigenen Ebene, die die Kamera nicht mitzoomt) und ist korrekt: Linksklick =
# Feuerball, Leertaste = Blink; der Knopf zum Werfen entfällt. Die Tasten setzt `InputActionText`
# aus der InputMap ein (Regel 3), der Satz steht in der `BossEncounterUiConfig`. Mit der
# Entscheidung des Kampfes verschwindet der Hinweis (der Ergebnis-Bildschirm übernimmt). Die
# Referenz hat dazu keinen Test, alle Tests sind neu.

const EXPECTED_HINT: String = (
	"Bewegen: WASD  ·  Zielen: Maus  ·  Feuerball: Linksklick (halten: Dauerfeuer)"
	+ "  ·  Blink: Leertaste (in Laufrichtung)  ·  Verlassen: Esc"
)

const CHANGED_ACTIONS: Array[StringName] = [&"blink", &"ui_cancel", &"move_up"]

var _saved_events: Dictionary[StringName, Array] = {}


func before_each() -> void:
	super.before_each()
	for action in CHANGED_ACTIONS:
		_saved_events[action] = InputMap.action_get_events(action)


func after_each() -> void:
	# Ein Test, der die InputMap ändert, stellt sie wieder her.
	for action in CHANGED_ACTIONS:
		InputMap.action_erase_events(action)
		for saved_event: InputEvent in _saved_events[action]:
			InputMap.action_add_event(action, saved_event)
	super.after_each()


func _rebind(action: StringName, keycode: Key) -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, key_event)


func _hint_of(arena: BossArena) -> Label:
	return arena.get_node("%HintLabel") as Label


func test_the_hint_names_the_real_controls() -> void:
	var arena := build_arena_with_boss()

	assert_eq(_hint_of(arena).text, EXPECTED_HINT)


func test_the_hint_says_fireball_is_the_left_click_and_blink_is_the_space_bar() -> void:
	var arena := build_arena_with_boss()

	var hint := _hint_of(arena).text

	assert_string_contains(hint, "Feuerball: Linksklick")
	assert_string_contains(hint, "Blink: Leertaste")


func test_the_hint_does_not_repeat_the_outdated_text_of_the_reference() -> void:
	var arena := build_arena_with_boss()

	var hint := _hint_of(arena).text

	assert_false(hint.contains("Werfen"), "Die Referenz: Linksklick oder Leertaste zum Werfen")
	assert_false(hint.contains("Linksklick oder Leertaste"))


func test_the_hint_follows_the_input_map() -> void:
	_rebind(&"blink", KEY_Q)

	var arena := build_arena_with_boss()

	assert_string_contains(_hint_of(arena).text, "Blink: Q")
	assert_false(_hint_of(arena).text.contains("Leertaste"))


func test_the_movement_keys_and_the_key_to_leave_come_from_the_input_map_too() -> void:
	_rebind(&"move_up", KEY_E)
	_rebind(&"ui_cancel", KEY_BACKSPACE)

	var arena := build_arena_with_boss()

	assert_string_contains(_hint_of(arena).text, "Bewegen: EASD")
	assert_string_contains(_hint_of(arena).text, "Verlassen: Backspace")


func test_there_is_no_button_on_the_screen_to_throw_a_fireball() -> void:
	# Beschluss 13: Der Knopf `throwFireball()` der Referenz entfällt. Die einzigen Knöpfe der Arena
	# gehören dem Ergebnis-Bildschirm und dem Pausenmenü.
	var arena := build_arena_with_boss()
	var result_screen := result_screen_of(arena)
	var pause_menu := arena.get_node("%PauseMenu") as BossPauseMenu

	var buttons_outside_the_result := 0
	for button in arena.find_children("*", "Button", true, false):
		if not result_screen.is_ancestor_of(button) and not pause_menu.is_ancestor_of(button):
			buttons_outside_the_result += 1

	assert_eq(buttons_outside_the_result, 0)


func test_the_hint_is_visible_while_the_fight_runs() -> void:
	var arena := build_arena_with_boss()

	run_frames(arena, 10, AIM)

	assert_true(_hint_of(arena).is_visible_in_tree())


func test_the_hint_disappears_with_the_decision() -> void:
	var arena := build_arena_with_boss()
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_false(_hint_of(arena).visible)


func test_the_hint_lies_in_a_layer_the_camera_does_not_zoom_and_does_not_catch_clicks() -> void:
	var arena := build_arena_with_boss()

	var layer := _hint_of(arena).find_parent("HudLayer") as CanvasLayer

	assert_not_null(layer)
	assert_lt(layer.layer, result_screen_of(arena).get_parent().layer, "unter dem Ergebnis")
	var margin := _hint_of(arena).get_parent() as Control
	assert_eq(margin.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_hint_of(arena).mouse_filter, Control.MOUSE_FILTER_IGNORE)
