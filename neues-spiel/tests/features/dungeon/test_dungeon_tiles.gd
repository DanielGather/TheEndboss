extends UiStateTestCase

# Neu (PRD UI-Überarbeitung, Etappe 7): Die Dungeon-Auswahl zeigt eine Kachel je Dungeon (nach
# `sort_order`): ein Bild aus seinen Gegnern vor einem Schein in seiner Akzentfarbe (Regel 14),
# Name, gewählte Stufe, Fortschritt und die Bewertung der gewählten Stufe als Plakette. Ein
# gesperrter Dungeon hat ein abgeblendetes Bild (seit PRD GUI-Untermenüs P14 nicht mehr die ganze
# Kachel), nennt, was fehlt, und lässt sich nicht öffnen. Die echte Krypta.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel


func _build_panel(save_data: SaveData = null) -> DungeonPanel:
	start_game_with(save_data if save_data != null else SaveData.create_new(game_content))
	_panel = add_child_autofree(PanelScene.instantiate()) as DungeonPanel
	return _panel


func test_there_is_one_tile_per_dungeon_in_the_order_of_the_content() -> void:
	_build_panel()

	var names: Array[String] = []
	for tile in _panel.get_tiles():
		names.append(tile.get_name_text())
	var expected: Array[String] = []
	for dungeon in game_content.dungeon.get_dungeons_sorted():
		expected.append(dungeon.display_name)
	assert_eq(names, expected)


func test_a_tile_shows_the_chosen_tier_the_progress_and_the_rating() -> void:
	_build_panel()

	var tile := _panel.get_tiles()[0]

	assert_eq(tile.get_tier_text(), "Stufe 1")
	assert_eq(tile.get_record_text(), "Noch keine Stufe geschafft")
	assert_ne(tile.get_rating_text(), "")


func test_a_cleared_tier_shows_on_the_tile() -> void:
	_build_panel()

	GameState.record_dungeon_result(game_content.dungeon.get_first_dungeon(), 1, true)

	assert_eq(_panel.get_tiles()[0].get_record_text(), "Höchste Stufe: 1")


func test_a_tile_shows_a_monster_of_the_dungeon_and_its_accent() -> void:
	_build_panel()
	var crypt := game_content.dungeon.get_first_dungeon()

	var tile := _panel.get_tiles()[0]

	assert_eq(tile.get_portrait().get_clip(), crypt.portrait_sprite.walk)
	assert_eq(tile.get_portrait().get_draw_scale(), crypt.portrait_scale)
	assert_eq(tile.get_accent_color(), crypt.accent_color)


func test_a_locked_dungeon_is_dimmed_and_says_what_is_missing() -> void:
	var crypt := game_content.dungeon.get_first_dungeon()
	var tower := DungeonConfigFixture.build_dungeon("tower")
	tower.sort_order = 99
	tower.unlock_requirement = DungeonUnlockRequirement.new()
	tower.unlock_requirement.dungeon_id = crypt.id
	tower.unlock_requirement.tier = 5
	var content := game_content.duplicate() as GameContent
	content.dungeon = game_content.dungeon.duplicate() as DungeonContent
	content.dungeon.dungeons = [crypt, tower] as Array[DungeonDef]
	GameState.setup(content, SaveService)
	_build_panel(SaveData.create_new(content))

	var tower_tile := _panel.get_tiles()[1]

	assert_true(tower_tile.is_locked)
	assert_eq(
		(tower_tile.get_node("%PortraitArea") as Control).modulate,
		_panel.ui_config.locked_modulate,
		"Bild abgeblendet"
	)
	assert_string_contains(tower_tile.get_record_text(), "Gesperrt")
	assert_eq(tower_tile.get_rating_text(), "", "gesperrt: keine Bewertung")
	assert_false(_panel.get_tiles()[0].is_locked)
