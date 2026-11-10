extends SmeltingPanelTestCase

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Das Herstellen im Schmelz-Fenster löst `CRAFT_DONE`
# oder bei einem Fehlschlag `UI_DENY` aus (die Werte: test_smelting_panel_crafting.gd).


func before_each() -> void:
	super.before_each()
	AudioTestHelper.install_probe([SoundEvent.Id.CRAFT_DONE, SoundEvent.Id.UI_DENY])


func after_each() -> void:
	AudioTestHelper.restore()


func test_a_successful_make_plays_craft_done() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")

	craft_button_of(panel).pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CRAFT_DONE), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_DENY), 0)


func test_a_refused_make_plays_deny() -> void:
	var panel := build_panel()
	start_game_with(new_character_with_inventory({"raw_ore_copper": 10}))
	choose(panel, "smelt_ingot_copper")
	craft_button_of(panel).pressed.emit()
	AudioTestHelper.install_probe([SoundEvent.Id.CRAFT_DONE, SoundEvent.Id.UI_DENY])

	craft_button_of(panel).pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.UI_DENY), 1)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CRAFT_DONE), 0)
