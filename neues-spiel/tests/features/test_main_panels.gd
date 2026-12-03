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


func test_smelting_shows_the_smelting_panel() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.SMELTING) is SmeltingPanel)


func test_smithing_shows_the_smithing_panel() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.SMITHING) is SmithingPanel)


func test_the_jeweler_shows_the_jewelcrafting_panel() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.JEWELCRAFTING) is JewelcraftingPanel)


func test_the_boss_shows_the_boss_selection() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.BOSS) is BossSelectPanel)


func test_the_dungeon_shows_the_dungeon_panel() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.DUNGEON) is DungeonPanel)


func test_the_character_shows_the_character_screen() -> void:
	var main := build_main()

	var character_screen := main.get_panel(FeatureFlags.Feature.CHARACTER)
	assert_not_null(character_screen.find_child("StatList", true, false))
	assert_not_null(character_screen.find_child("GridHost", true, false))


func test_the_profile_shows_the_profile_screen() -> void:
	var main := build_main()

	var profile_screen := main.get_panel(FeatureFlags.Feature.PROFILE)
	assert_not_null(profile_screen.find_child("AccountStatsPanel", true, false))
	assert_not_null(profile_screen.find_child("ResetProgressButton", true, false))


func test_the_shop_shows_the_shop_panel() -> void:
	var main := build_main()

	assert_true(main.get_panel(FeatureFlags.Feature.SHOP) is ShopPanel)


func test_every_feature_has_a_real_panel() -> void:
	var main := build_main()

	assert_eq(panels(main).size(), 10, "elf Einträge, der Passivbaum ist ein Vollbild")
	for panel in panels(main):
		assert_false(panel is BossArena)
		assert_false(panel is PlaceholderPanel)


func test_a_feature_without_a_scene_shows_the_placeholder() -> void:
	var main := _build_main_with_an_unbuilt_dungeon()

	assert_eq(panels(main).size(), 10)
	assert_true(main.get_panel(FeatureFlags.Feature.DUNGEON) is PlaceholderPanel)


func test_the_placeholder_names_the_feature_and_says_it_comes_later() -> void:
	var main := _build_main_with_an_unbuilt_dungeon()

	for button in nav_buttons(main):
		if button.text == "Dungeon":
			button.pressed.emit()

	var placeholder := main.get_panel(FeatureFlags.Feature.DUNGEON) as PlaceholderPanel
	assert_true(placeholder.visible)
	var title := placeholder.get_node("%TitledPanel").get_node("%TitleLabel") as Label
	assert_eq(title.text, "DUNGEON")
	assert_eq((placeholder.get_node("%MessageLabel") as Label).text, "Kommt später.")


func test_every_encyclopedia_button_opens_its_page() -> void:
	var main := build_main()
	var screen := main.get_panel(FeatureFlags.Feature.ENCYCLOPEDIA) as EncyclopediaScreen
	var buttons := main.find_children("*", "EncyclopediaButton", true, false)
	assert_gte(buttons.size(), 5, "Dungeon, Boss, Shop, Talente, Charakter")

	for button: EncyclopediaButton in buttons:
		if button.page == InfoSection.Category.BOSS_ATTACKS:
			button.subject_id = EncyclopediaSource.BOSS_PREFIX + "warlock"
		button.pressed.emit()
		assert_true(screen.visible)
		var tabs := screen.get_node("%PageTabs") as UiTabs
		assert_eq(
			screen.get_page_titles()[tabs.get_selected()],
			screen.get_info_panel().texts.get_category_label(button.page)
		)


# Neu (PRD GUI-Untermenüs P7): Auch der Enzyklopädie-Knopf eines Fensters, das erst später aufgeht
# (Station im Lager der Charakter-Seite), öffnet seine Seite.
func test_the_encyclopedia_button_of_a_later_opened_window_opens_its_page() -> void:
	var main := build_main()
	var base := new_character_with_inventory({})
	var storage: Array[GridItemEntry] = base.holdings.storage_grid.duplicate()
	storage.append(GridItemEntry.create("smelter-1", "station_smelter", 6, 2, 0))
	start_game_with(base.with_holdings(base.holdings.with_storage_grid(storage)))
	var screen := main.get_panel(FeatureFlags.Feature.ENCYCLOPEDIA) as EncyclopediaScreen
	var character := main.get_panel(FeatureFlags.Feature.CHARACTER)
	var storage_board := character.find_child("StorageBoard", true, false) as ItemGridBoard
	storage_board.bag_open_requested.emit("smelter-1")
	var manager := character.find_child("WindowManager", true, false) as InventoryWindowManager
	var window := manager.get_open_window(&"smelter-1")
	var button := (
		window.find_children("*", "EncyclopediaButton", true, false)[0] as EncyclopediaButton
	)

	button.pressed.emit()

	assert_true(screen.visible)
	var tabs := screen.get_node("%PageTabs") as UiTabs
	assert_eq(
		screen.get_page_titles()[tabs.get_selected()],
		screen.get_info_panel().texts.get_category_label(InfoSection.Category.SMELTING)
	)
