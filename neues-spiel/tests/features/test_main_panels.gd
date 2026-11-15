extends MainTestCase

# Portiert aus App.tsx und featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen
# dafür): welches Panel zu welchem Feature der Navigation gehört. Panels haben Schmelze, Schmiede,
# Juwelier, Boss (die Boss-Auswahl), Dungeon (das Dungeon-Fenster), Charakter und Profil. Die
# Boss-Auswahl öffnet die Arena (test_main_fullscreen.gd), das Dungeon-Fenster die Welt
# (test_main_dungeon.gd).
# Ein Eintrag ohne Szene zeigt den Platzhalter "kommt später" (in der echten Registry gibt es
# keinen mehr; der Test nimmt eine Kopie, in der dem Dungeon die Szene fehlt).
# Navigation, Laden und Ladefehler: test_main.gd.

const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"


## Die Hauptszene mit einer Registry, in der der Dungeon keine Szene hat.
func _build_main_with_an_unbuilt_dungeon() -> MainScreen:
	var registry := (load(REGISTRY_PATH) as FeatureRegistry).duplicate(true) as FeatureRegistry
	registry.get_entry(FeatureFlags.Feature.DUNGEON).panel_scene = null
	var main := MainScene.instantiate() as MainScreen
	main.registry = registry
	return add_child_autofree(main) as MainScreen


func test_the_first_panel_is_the_smelting_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[0] is SmeltingPanel)


func test_the_second_panel_is_the_smithing_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[1] is SmithingPanel)


func test_the_third_panel_is_the_jewelcrafting_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[2] is JewelcraftingPanel)


func test_the_fourth_panel_is_the_boss_selection() -> void:
	var main := build_main()

	assert_true(panels(main)[3] is BossSelectPanel)


func test_the_fifth_panel_is_the_dungeon_panel() -> void:
	var main := build_main()

	assert_true(panels(main)[4] is DungeonPanel)


func test_the_sixth_panel_is_the_character_screen() -> void:
	var main := build_main()

	var character_screen := panels(main)[5]
	assert_not_null(character_screen.find_child("StatList", true, false))
	assert_not_null(character_screen.find_child("GridHost", true, false))


func test_the_seventh_panel_is_the_profile_screen() -> void:
	var main := build_main()

	var profile_screen := panels(main)[6]
	assert_not_null(profile_screen.find_child("AccountStatsPanel", true, false))
	assert_not_null(profile_screen.find_child("ResetProgressButton", true, false))


func test_every_feature_has_a_real_panel() -> void:
	var main := build_main()

	assert_eq(panels(main).size(), 8, "neun Einträge, der Passivbaum ist ein Vollbild")
	for panel in panels(main):
		assert_false(panel is BossArena)
		assert_false(panel is PlaceholderPanel)


func test_a_feature_without_a_scene_shows_the_placeholder() -> void:
	var main := _build_main_with_an_unbuilt_dungeon()

	assert_eq(panels(main).size(), 8)
	assert_true(panels(main)[4] is PlaceholderPanel)


func test_the_placeholder_names_the_feature_and_says_it_comes_later() -> void:
	var main := _build_main_with_an_unbuilt_dungeon()

	nav_buttons(main)[4].pressed.emit()

	var placeholder := panels(main)[4] as PlaceholderPanel
	assert_true(placeholder.visible)
	var title := placeholder.get_node("%TitledPanel").get_node("%TitleLabel") as Label
	assert_eq(title.text, "DUNGEON")
	assert_eq((placeholder.get_node("%MessageLabel") as Label).text, "Kommt später.")
