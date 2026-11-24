extends GutTest

# PRD_Beute_Fortschrittskette 8.3 und 9 im Ergebnisfenster: „Truhen: 2 eingesammelt, 1 verloren“,
# die eingesammelten Truhen in einer Reihe; nacheinander öffnet sich jede, ihr Inhalt erscheint
# darunter. Klick oder Leertaste öffnet alle übrigen sofort und drückt dabei keinen Knopf. Ohne
# Truhen bleibt die Reihe weg. Dazu die Zeile zum Schatz-Goblin des Laufs.

const ScreenScene = preload("res://src/features/dungeon/ui/dungeon_result_screen.tscn")

var _screen: DungeonResultScreen
var _chests: ChestConfig
var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()
	_chests = _content.dungeon.chests.duplicate(true) as ChestConfig
	_screen = ScreenScene.instantiate() as DungeonResultScreen
	add_child_autofree(_screen)
	_screen.visible = true


func _log(collected: Array[ChestTier.Tier], lost: int) -> ChestRunLog:
	var chest_log := ChestRunLog.new()
	for tier in collected:
		var contents: Array[RolledItemDrop] = [RolledItemDrop.create("ingot_copper", 4)]
		chest_log.collected.append(RolledChest.create(tier, contents))
	chest_log.lost_count = lost
	return chest_log


func _show(chest_log: ChestRunLog, goblins: TreasureGoblinStats = null) -> ChestRevealRow:
	var run_goblins := goblins if goblins != null else TreasureGoblinStats.create()
	_screen.show_chests_and_goblin(chest_log, _chests, run_goblins, _content)
	return _screen.get_chest_row()


func _press_accept() -> void:
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	Input.parse_input_event(accept)


func test_the_summary_and_one_card_per_collected_chest() -> void:
	var row := _show(_log([ChestTier.Tier.BRONZE, ChestTier.Tier.GOLD], 1))

	assert_true(row.visible)
	assert_eq((row.get_node("%SummaryLabel") as Label).text, "Truhen: 2 eingesammelt, 1 verloren")
	assert_eq(row.get_cards().size(), 2)
	assert_false(row.get_cards()[0].is_open(), "öffnet sich erst nach dem Wackeln")
	assert_true(row.is_revealing())


func test_the_chests_open_one_after_another_and_show_their_contents() -> void:
	var row := _show(_log([ChestTier.Tier.BRONZE, ChestTier.Tier.SILVER], 0))
	var reveal := _chests.reveal

	await wait_seconds(reveal.shake_s + reveal.open_s + 0.1)
	assert_true(row.get_cards()[0].is_open())
	assert_false(row.get_cards()[1].is_open())
	assert_eq(row.get_cards()[0].get_content_texts(), ["4× Kupferbarren"] as Array[String])

	await wait_seconds(2.0 * reveal.delay_between_s + reveal.shake_s + reveal.open_s + 0.4)
	assert_true(row.get_cards()[1].is_open())
	assert_false(row.is_revealing())
	assert_false((row.get_node("%SkipHintLabel") as Label).visible)


func test_accept_opens_all_at_once_and_presses_no_button() -> void:
	var retries: Array[bool] = []
	_screen.retry_requested.connect(func() -> void: retries.append(true))
	var row := _show(_log([ChestTier.Tier.BRONZE, ChestTier.Tier.GOLD, ChestTier.Tier.SILVER], 0))
	(_screen.get_node("%RetryButton") as Button).grab_focus()

	_press_accept()
	await wait_physics_frames(2)

	for card in row.get_cards():
		assert_true(card.is_open())
	assert_false(row.is_revealing())
	assert_eq(retries.size(), 0)


func test_each_opening_chest_is_heard() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.CHEST_OPEN] as Array[SoundEvent.Id])
	var reveal := _chests.reveal
	_show(_log([ChestTier.Tier.BRONZE], 0))

	await wait_seconds(reveal.shake_s + reveal.open_s + 0.1)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHEST_OPEN), 1)
	AudioTestHelper.restore()


func test_rare_contents_flash_in_the_rare_color_with_their_sound() -> void:
	AudioTestHelper.install_probe([SoundEvent.Id.RARE_DROP] as Array[SoundEvent.Id])
	var chest_log := ChestRunLog.new()
	var contents: Array[RolledItemDrop] = [
		RolledItemDrop.create("ingot_copper", 4), RolledItemDrop.create("raw_ore_iron", 10, true)
	]
	chest_log.collected.append(RolledChest.create(ChestTier.Tier.BRONZE, contents))
	var row := _show(chest_log)
	var card := row.get_cards()[0]

	assert_eq(card.get_content_texts()[0], "10× Eisenerz", "Seltenes zuerst")
	await wait_seconds(_chests.reveal.shake_s + _chests.reveal.open_s + 0.1)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RARE_DROP), 1)
	var rare_label := card.find_children("Label", "Label", true, false)[0] as Label
	assert_eq(rare_label.get_theme_color(&"font_color"), _content.loot_feedback.rare_color)
	AudioTestHelper.restore()


func test_gold_in_a_chest_has_its_own_line() -> void:
	var chest_log := ChestRunLog.new()
	var contents: Array[RolledItemDrop] = [RolledItemDrop.create("ingot_copper", 4)]
	chest_log.collected.append(RolledChest.create(ChestTier.Tier.GOLD, contents, 100))
	var row := _show(chest_log)

	assert_eq(
		row.get_cards()[0].get_content_texts(), ["4× Kupferbarren", "100 Gold"] as Array[String]
	)


func test_rare_loot_stands_first_in_the_loot_list() -> void:
	var loot: Dictionary[String, int] = {"ingot_copper": 12, "raw_ore_iron": 10}
	_screen.show_result(
		DungeonRunResult.create(DungeonRun.Ending.DIED, 60.0, 2, 10, 100.0, loot), _content
	)

	_screen.show_chests_and_goblin(
		_log([], 0),
		_chests,
		TreasureGoblinStats.create(),
		_content,
		{"raw_ore_iron": true} as Dictionary[String, bool]
	)

	assert_eq(_screen.get_loot_texts(), ["10× Eisenerz", "12× Kupferbarren"] as Array[String])


func test_without_chests_the_row_stays_hidden() -> void:
	var row := _show(_log([], 0))

	assert_false(row.visible)
	assert_false(row.is_revealing())


func test_lost_chests_alone_still_show_the_summary() -> void:
	var row := _show(_log([], 2))

	assert_true(row.visible)
	assert_eq(row.get_cards().size(), 0)


func test_the_treasure_goblin_line() -> void:
	_show(_log([], 0), TreasureGoblinStats.create(1, 1, 0))
	assert_eq(_screen.get_goblin_text(), "Schatz-Goblin erlegt")

	_show(_log([], 0), TreasureGoblinStats.create(1, 0, 1))
	assert_eq(_screen.get_goblin_text(), "Schatz-Goblin entkommen")

	_show(_log([], 0))
	assert_eq(_screen.get_goblin_text(), "")
