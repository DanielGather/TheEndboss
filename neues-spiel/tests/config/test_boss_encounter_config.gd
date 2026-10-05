extends GutTest

# Portiert aus BossMinigamePanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# `BOSS_ID` ("warlock") steht dort fest im Code und ist zugleich die ID der Beutetabelle. Neu in
# Phase 7d: die
# Wartezeit zwischen dem Tod des Boss und dem Ergebnis-Bildschirm (die Referenz zeigt ihn sofort,
# hier bleibt Zeit für den `death`-Clip des Boss, der in 7c dazukam). Die Wartezeit nach dem Tod der
# Spielfigur steht in der `WizardSpriteConfig` (`death_result_delay_ms`, Referenz: 1200).
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# und der Verweis auf die Beutetabelle.

const CONFIG_DIRECTORY: String = "res://src/config"
const BOSS_ENCOUNTER_CONFIG_PATH: String = "res://src/config/boss_encounter_config.tres"


func test_all_boss_encounter_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossEncounterConfig)

	assert_gt(all_configs.size(), 0, "Keine BossEncounterConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as BossEncounterConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_has_the_boss_of_the_reference_and_a_delay_for_its_death_clip() -> void:
	var config := load(BOSS_ENCOUNTER_CONFIG_PATH) as BossEncounterConfig
	assert_not_null(
		config, "%s lässt sich nicht als BossEncounterConfig laden" % BOSS_ENCOUNTER_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.boss_id, "warlock", "BOSS_ID in BossMinigamePanel.tsx")
	# Der `death`-Clip des Boss dauert 875 ms (7 Bilder, 8 fps): Der Bildschirm kommt danach.
	assert_eq(config.victory_result_delay_ms, 1200)
	assert_gt(float(config.victory_result_delay_ms), 875.0)


func test_the_boss_of_the_real_config_has_a_loot_table() -> void:
	# Die ID ist die der Beutetabelle: Ohne sie gäbe es nach dem Sieg nichts zu wählen und
	# `GameState.record_boss_result` lehnte das Ergebnis ab.
	var config := load(BOSS_ENCOUNTER_CONFIG_PATH) as BossEncounterConfig
	var game_content := SaveFixture.load_content()

	assert_not_null(game_content.get_boss_loot_table(config.boss_id))


func test_a_default_config_has_no_problems() -> void:
	assert_eq(BossEncounterConfig.new().validate(), [] as Array[String])


func test_an_empty_boss_id_is_rejected() -> void:
	var config := BossEncounterConfig.new()
	config.boss_id = ""

	assert_string_contains(" ".join(config.validate()), "boss_id")


func test_a_negative_delay_is_rejected_and_zero_is_allowed() -> void:
	var config := BossEncounterConfig.new()

	config.victory_result_delay_ms = -1
	assert_string_contains(" ".join(config.validate()), "victory_result_delay_ms")

	config.victory_result_delay_ms = 0
	assert_eq(config.validate(), [] as Array[String], "0 = der Ergebnis-Bildschirm kommt sofort")
