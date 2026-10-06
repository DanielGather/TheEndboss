extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonStartScreen.tsx): Überschrift, Einleitung mit den
# Tasten aus der InputMap (Bewegen, Pause) und dem automatischen Zielen des Feuerballs, die
# Fähigkeit aus ihrer Config, "Dungeon betreten" und "Zurück" als Wünsche.

const StartScreenScene = preload("res://src/features/dungeon/ui/dungeon_start_screen.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _saved_move_up_events: Array[InputEvent] = []


func before_each() -> void:
	_saved_move_up_events = InputMap.action_get_events(&"move_up")


func after_each() -> void:
	InputMap.action_erase_events(&"move_up")
	for event in _saved_move_up_events:
		InputMap.action_add_event(&"move_up", event)


func _build_screen() -> DungeonStartScreen:
	var screen := StartScreenScene.instantiate() as DungeonStartScreen
	add_child_autofree(screen)
	return screen


func test_the_title_and_the_buttons_come_from_the_config() -> void:
	var screen := _build_screen()

	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Dungeon")
	assert_eq((screen.get_node("%EnterButton") as Button).text, "Dungeon betreten")
	assert_eq((screen.get_node("%BackButton") as Button).text, "Zurück")


func test_the_intro_names_wasd_and_esc_and_says_that_the_fireball_aims_by_itself() -> void:
	var intro := (_build_screen().get_node("%IntroLabel") as Label).text

	assert_string_contains(intro, "Bewegen: WASD")
	assert_string_contains(intro, "Pause: Esc")
	assert_string_contains(intro, "Feuerball zielt von selbst")


func test_the_intro_follows_the_input_map() -> void:
	InputMap.action_erase_events(&"move_up")
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_Z
	InputMap.action_add_event(&"move_up", key_event)

	var intro := (_build_screen().get_node("%IntroLabel") as Label).text

	assert_string_contains(intro, "Bewegen: ZASD")


func test_the_ability_shows_name_and_description_of_its_config() -> void:
	var screen := _build_screen()
	var fireball := (load(ABILITIES_PATH) as DungeonAbilitiesConfig).fireball

	screen.show_ability(fireball)

	assert_eq((screen.get_node("%AbilityNameLabel") as Label).text, "Feuerball")
	assert_eq(
		(screen.get_node("%AbilityDescriptionLabel") as Label).text,
		"Feuert automatisch auf den nächsten Gegner in Reichweite."
	)


func test_the_buttons_report_the_wishes() -> void:
	var screen := _build_screen()
	watch_signals(screen)

	(screen.get_node("%EnterButton") as Button).pressed.emit()
	(screen.get_node("%BackButton") as Button).pressed.emit()

	assert_signal_emit_count(screen, "enter_requested", 1)
	assert_signal_emit_count(screen, "back_requested", 1)


func test_open_shows_the_screen_with_the_focus_on_enter() -> void:
	var screen := _build_screen()

	screen.open()

	assert_true(screen.visible)
	assert_true((screen.get_node("%EnterButton") as Button).has_focus())


func test_close_hides_the_screen() -> void:
	var screen := _build_screen()
	screen.open()

	screen.close()

	assert_false(screen.visible)
