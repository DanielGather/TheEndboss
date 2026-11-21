extends GutTest

# Neu, ohne TS-Vorlage: Die Autoloads stehen in project.godot und starten mit dem Projekt. Der
# echte `GameState` lädt den Spielstand nicht von selbst (das macht `start()` aus der Hauptszene,
# Phase 5b), sonst berührte jeder Testlauf den echten Spielstand unter `user://`.

const GameStateScript = preload("res://src/autoloads/game_state.gd")
const SaveServiceScript = preload("res://src/autoloads/save_service.gd")
const InterfaceServiceScript = preload("res://src/autoloads/interface_service.gd")


func test_the_save_service_is_registered_as_an_autoload() -> void:
	var registered_service := get_tree().root.get_node_or_null("SaveService") as SaveServiceScript

	assert_not_null(registered_service, "SaveService fehlt in [autoload] von project.godot")
	assert_true(registered_service is SaveServiceScript)


func test_the_game_state_is_registered_as_an_autoload_with_the_game_content() -> void:
	var registered_state := get_tree().root.get_node_or_null("GameState") as GameStateScript

	assert_not_null(registered_state, "GameState fehlt in [autoload] von project.godot")
	assert_true(registered_state is GameStateScript)
	assert_not_null(registered_state.game_content)
	assert_eq(registered_state.game_content.validate(), [])


func test_the_autoloads_do_not_touch_the_real_save_when_the_project_starts() -> void:
	var registered_state := get_tree().root.get_node_or_null("GameState") as GameStateScript
	var registered_service := get_tree().root.get_node_or_null("SaveService") as SaveServiceScript

	assert_eq(registered_state.load_state, GameStateScript.LoadState.NOT_LOADED)
	assert_false(registered_service.has_repository())


func test_the_interface_service_is_registered_with_a_valid_config() -> void:
	var registered_service := (
		get_tree().root.get_node_or_null("InterfaceService") as InterfaceServiceScript
	)

	assert_not_null(registered_service, "InterfaceService fehlt in [autoload] von project.godot")
	assert_not_null(registered_service.interface_config)
	assert_eq(registered_service.interface_config.validate(), [] as Array[String])
