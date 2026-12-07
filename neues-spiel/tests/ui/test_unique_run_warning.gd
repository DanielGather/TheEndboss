extends UiStateTestCase

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): die Warnung vor einem Lauf
# und Boss-Kampf, solange ein Unikat im aktiven Raster liegt; sie steht in beiden Fenstern.

const DungeonBarScene = preload("res://src/features/dungeon/panel/dungeon_bar.tscn")
const BossWindowScene = preload("res://src/features/boss_arena/boss_detail_window.tscn")


func _save_with_bearer(in_active_grid: bool) -> SaveData:
	var values := SaveFixture.rolled_piece(&"life", 3, 0.5, [], 0, "warlock")
	return SaveFixture.with_gear_piece(
		SaveData.create_new(game_content),
		"bearer-1",
		"unique_ember_bearer",
		values,
		in_active_grid,
		game_content
	)


func _texts(warning: UniqueRunWarning) -> Array[String]:
	var texts: Array[String] = []
	for child in warning.get_children():
		texts.append((child as Label).text)
	return texts


func test_a_worn_unique_shows_its_warning_in_red() -> void:
	start_game_with(_save_with_bearer(true))
	var warning := add_child_autofree(UniqueRunWarning.new()) as UniqueRunWarning

	assert_true(warning.visible)
	assert_eq(_texts(warning), ["Unikat: Du brennst"] as Array[String])
	assert_eq((warning.get_child(0) as Label).theme_type_variation, &"DangerLabel")


func test_a_unique_in_the_storage_shows_nothing() -> void:
	start_game_with(_save_with_bearer(false))
	var warning := add_child_autofree(UniqueRunWarning.new()) as UniqueRunWarning

	assert_false(warning.visible)
	assert_eq(warning.get_child_count(), 0)


func test_both_windows_carry_the_warning() -> void:
	start_game_with(_save_with_bearer(true))

	for scene: PackedScene in [DungeonBarScene, BossWindowScene]:
		var window := add_child_autofree(scene.instantiate()) as Control
		var warning := window.get_node("%UniqueRunWarning") as UniqueRunWarning

		assert_not_null(warning, scene.resource_path)
		if warning != null:
			assert_eq(_texts(warning), ["Unikat: Du brennst"] as Array[String])
