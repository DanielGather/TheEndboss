extends UiStateTestCase

# Neu (PRD Talentbäume der Zauber 8, Etappe 2): Links im Talente-Screen steht eine Leiste mit einem
# Eintrag je Zauber. Bekannte Zauber zeigen Namen, Kills und den nächsten Rang, unbekannte ein
# Schloss und „???“; ein Zauber ohne Baum zeigt beim Anklicken seine Kills und „Talente folgen“.
# Erwartete Werte aus der echten Config: Feuerball Rang 1 ab 200, Rang 2 ab 1.000 Kills;
# Seit Etappe 12 hat jeder Zauber einen Baum: Für „Zauber ohne Baum“ nehmen die Tests der Runenmine
# ihren Baum aus einem Test-Pool (`_start_without_mine_tree`).

const TalentsScreenScene = preload("res://src/features/talents/talents_screen.tscn")
const FIREBALL: StringName = &"fireball"
const MINE: StringName = &"rune_mine"


func _save(kills: Dictionary[StringName, int], found: PackedStringArray = []) -> SaveData:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
	for ability_id in kills:
		mastery[ability_id] = AbilityMasteryProgress.create(ability_id, kills[ability_id])
	var save := SaveData.create_new(game_content).with_ability_mastery(mastery)
	return save.with_meta_progression(save.meta_progression.with_found_items(found))


## Startet das Spiel mit einem Inhalt, dessen Talent-Pool keinen Baum der Runenmine hat (eine Kopie;
## der geladene Pool bleibt unverändert). `after_each` stellt den echten Inhalt wieder her.
func _start_without_mine_tree(save: SaveData) -> void:
	var content := game_content.duplicate() as GameContent
	var pool := game_content.mastery.duplicate() as MasteryPoolConfig
	var trees: Array[AbilityMasteryTreeDef] = []
	for tree in game_content.mastery.trees:
		if tree.ability_id != MINE:
			trees.append(tree)
	pool.trees = trees
	content.mastery = pool
	GameState.setup(content, SaveService)
	start_game_with(save)


func _build_screen(is_debug_build: bool = false) -> TalentsScreen:
	var screen := TalentsScreenScene.instantiate() as TalentsScreen
	screen.is_debug_build = is_debug_build
	return add_child_autofree(screen) as TalentsScreen


func _entries(screen: TalentsScreen) -> Array[TalentSpellButton]:
	var buttons: Array[TalentSpellButton] = []
	for child in screen.get_node("%AbilityList").get_children():
		if child is TalentSpellButton:
			buttons.append(child as TalentSpellButton)
	return buttons


func _entry(screen: TalentsScreen, ability_id: StringName) -> TalentSpellButton:
	for button in _entries(screen):
		if button.ability_id == ability_id:
			return button
	return null


func _text(screen: TalentsScreen, unique_name: String) -> String:
	return (screen.get_node("%" + unique_name) as Label).text


func _visible(screen: TalentsScreen, unique_name: String) -> bool:
	return (screen.get_node("%" + unique_name) as Control).is_visible_in_tree()


func test_the_list_has_one_entry_per_spell_and_is_shown() -> void:
	start_game_with(_save({}))
	var screen := _build_screen()

	assert_true(_visible(screen, "AbilityList"))
	assert_eq(_entries(screen).size(), game_content.runes.skill_runes.size())
	assert_eq(_entries(screen)[0].ability_id, FIREBALL)
	assert_true(_entries(screen)[0].button_pressed, "der Feuerball ist gewählt")


func test_a_known_spell_shows_its_name_kills_and_next_rank() -> void:
	start_game_with(_save({FIREBALL: 250}))
	var screen := _build_screen()

	var fireball := _entry(screen, FIREBALL)
	assert_eq(fireball.get_name_text(), "Feuerball")
	assert_eq(fireball.get_kills_text(), "250 Kills")
	assert_eq(fireball.get_rank_text(), "Rang 2 ab 1.000")
	assert_false(fireball.disabled)


func test_after_the_last_rank_the_entry_says_so() -> void:
	start_game_with(_save({FIREBALL: 1234567}))
	var screen := _build_screen()

	assert_eq(_entry(screen, FIREBALL).get_kills_text(), "1.234.567 Kills")
	assert_eq(_entry(screen, FIREBALL).get_rank_text(), "Alle Ränge frei")


func test_an_unknown_spell_is_locked_and_hides_its_name() -> void:
	start_game_with(_save({}))
	var screen := _build_screen()

	var mine := _entry(screen, MINE)
	assert_true(mine.disabled)
	assert_eq(mine.get_name_text(), "🔒 ???")
	assert_eq(mine.get_kills_text(), "Rune noch nicht gefunden")
	assert_eq(mine.get_rank_text(), "")
	assert_false(mine.tooltip_text.contains("Runenmine"), "der Name bleibt verdeckt")


func test_a_known_spell_without_tree_says_its_talents_follow() -> void:
	_start_without_mine_tree(_save({MINE: 1234}, [RuneItemDef.skill_item_id(MINE)]))
	var screen := _build_screen()
	var mine := _entry(screen, MINE)

	assert_eq(mine.get_name_text(), "Runenmine")
	assert_eq(mine.get_kills_text(), "1.234 Kills")
	assert_eq(mine.get_rank_text(), "Talente folgen")

	mine.pressed.emit()

	assert_eq(_text(screen, "TreeTitleLabel"), "Runenmine-Talente")
	assert_eq(_text(screen, "KillsLabel"), "1.234 Kills")
	assert_eq(
		_text(screen, "NextRankLabel"),
		"Die Talente für Runenmine folgen. Deine Kills zählen schon jetzt für seinen Baum."
	)
	assert_true(_visible(screen, "AbilityList"), "die Leiste bleibt")
	assert_false(_visible(screen, "Glyph"))
	assert_false(_visible(screen, "NextRankBar"))
	assert_false(_visible(screen, "RespecHintLabel"))
	assert_false(_visible(screen, "ConfirmButton"))
	assert_false(_visible(screen, "PickHintLabel"))


func test_the_info_box_keeps_its_place_without_a_tree() -> void:
	_start_without_mine_tree(_save({}, [RuneItemDef.skill_item_id(MINE)]))
	var screen := _build_screen()
	await wait_process_frames(2)
	var fireball_x := (screen.get_node("%DetailPanel") as Control).global_position.x

	_entry(screen, MINE).pressed.emit()
	await wait_process_frames(2)

	assert_almost_eq(
		(screen.get_node("%DetailPanel") as Control).global_position.x, fireball_x, 1.0
	)


func test_clicking_the_shown_spell_again_keeps_the_selection() -> void:
	start_game_with(_save({FIREBALL: 200}))
	var screen := _build_screen()
	screen.select_node(0, 1)

	_entry(screen, FIREBALL).pressed.emit()

	assert_false((screen.get_node("%ConfirmButton") as Button).disabled, "die Auswahl bleibt")


func test_back_to_the_fireball_the_tree_returns() -> void:
	_start_without_mine_tree(_save({FIREBALL: 50}, [RuneItemDef.skill_item_id(MINE)]))
	var screen := _build_screen()
	_entry(screen, MINE).pressed.emit()

	_entry(screen, FIREBALL).pressed.emit()

	assert_eq(_text(screen, "TreeTitleLabel"), "Feuerball-Talente")
	assert_eq(_text(screen, "NextRankLabel"), "Noch 150 Kills bis Rang 1")
	assert_true(_visible(screen, "Glyph"))
	assert_true(_visible(screen, "NextRankBar"))
	assert_true(_visible(screen, "ConfirmButton"))


func test_new_kills_update_the_entry() -> void:
	start_game_with(_save({FIREBALL: 150}))
	var screen := _build_screen()

	GameState.debug_add_mastery_kills(FIREBALL, 100)

	assert_eq(_entry(screen, FIREBALL).get_kills_text(), "250 Kills")
	assert_eq(_entry(screen, FIREBALL).get_rank_text(), "Rang 2 ab 1.000")


func test_the_dev_kills_go_to_the_spell_without_tree() -> void:
	_start_without_mine_tree(_save({}, [RuneItemDef.skill_item_id(MINE)]))
	var screen := _build_screen(true)
	_entry(screen, MINE).pressed.emit()

	(screen.get_node("%DevRow").get_child(0) as Button).pressed.emit()

	assert_eq(GameState.get_mastery_progress(MINE).total_kills, 200)
	assert_eq(_text(screen, "KillsLabel"), "200 Kills")


func test_each_known_entry_carries_the_accent_of_its_rune_and_all_are_large_enough() -> void:
	var all_runes := PackedStringArray()
	for rune in game_content.runes.skill_runes:
		all_runes.append(RuneItemDef.skill_item_id(rune.id))
	start_game_with(_save({}, all_runes))
	var screen := _build_screen()
	await wait_process_frames(2)

	for index in _entries(screen).size():
		var button := _entries(screen)[index]
		assert_eq(button.get_accent_color(), game_content.runes.skill_runes[index].accent_color)
		assert_true(button.size.y >= 44.0, "%s: %s" % [button.ability_id, button.size.y])


func test_an_unknown_entry_does_not_give_its_color_away() -> void:
	start_game_with(_save({}))
	var screen := _build_screen()
	var ui := load("res://src/config/mastery/mastery_ui_config.tres") as MasteryUiConfig

	assert_eq(_entry(screen, MINE).get_accent_color(), ui.locked_color)
