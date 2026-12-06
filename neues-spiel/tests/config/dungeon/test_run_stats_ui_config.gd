extends GutTest

# Neu, ohne TS-Vorlage (Regel 8): Das Charakterfenster im Dungeon zeigt die Werte des Laufs. Der
# Config-Test lädt alle `.tres` der Klasse und ruft `validate()` auf; dazu die Zeilen mit den
# deutschen Zahlen, und dass Zeilen für nicht gewählte Upgrades fehlen.

const CONFIG_DIRECTORY: String = "res://src/config"


func _config() -> RunStatsUiConfig:
	return load(CONFIG_DIRECTORY + "/dungeon/run_stats_ui_config.tres") as RunStatsUiConfig


func _character() -> AbilityCharacterStats:
	var stats := AbilityCharacterStats.create(12.5, 0.18, 2.15, 0.1, 0.03, 10.0)
	stats.max_hp = 120.0
	stats.hp_regen = 1.2
	stats.move_speed = 340.0
	return stats


func _texts(lines: Array[RunStatLine]) -> PackedStringArray:
	var texts := PackedStringArray()
	for line in lines:
		texts.append(line.label if line.is_heading else "%s: %s" % [line.label, line.value_text])
	return texts


func test_all_run_stats_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, RunStatsUiConfig)

	assert_gt(all_configs.size(), 0, "Keine RunStatsUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(config.validate(), [] as Array[String])


func test_a_template_without_a_separator_or_placeholder_is_rejected() -> void:
	var config := RunStatsUiConfig.new()
	config.hp_format = "Leben {hp}"
	config.crit_chance_format = "Krit-Chance|ohne Platzhalter"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "hp_format")
	assert_string_contains(problems, "crit_chance_format")


func test_the_main_values_are_always_listed_with_german_numbers() -> void:
	var lines := _texts(_config().build_lines(_character(), AbilityEffectTally.new(), 80.0))

	var expected_lines: Array[String] = [
		"Leben: 80 / 120",
		"Lebensregeneration: 1,2 / s",
		"Lebensraub: 3 %",
		"Angriffsschaden: 1250 %",
		"Krit-Chance: 18 %",
		"Krit-Schaden: 215 %",
		"Bewegungsgeschwindigkeit: 340",
		"Plus-Schaden: +0 %",
		"AOE-Radius: +0 %",
	]
	for expected in expected_lines:
		assert_true(lines.has(expected), "%s in %s" % [expected, lines])


func test_the_chosen_upgrades_show_their_percent() -> void:
	var tally := AbilityEffectTally.new()
	tally.add_damage_bonus(15.0)
	tally.add_area_bonus(20.0)
	tally.add_pickup_radius_bonus(30.0)

	var lines := _texts(_config().build_lines(_character(), tally, 120.0))

	assert_true(lines.has("Plus-Schaden: +15 %"), str(lines))
	assert_true(lines.has("AOE-Radius: +20 %"), str(lines))
	assert_true(lines.has("Aufsammelradius: +30 %"), str(lines))


func test_rows_for_upgrades_nobody_chose_are_missing() -> void:
	var text := " ".join(_texts(_config().build_lines(_character(), AbilityEffectTally.new(), 1.0)))

	var hidden_words: Array[String] = [
		"Projektile", "Durchschlag", "Meteor", "Mantel", "Abklingzeit (Upgrades)"
	]
	for hidden in hidden_words:
		assert_false(text.contains(hidden), hidden)


func test_the_cooldown_of_the_upgrades_stops_at_the_limit_like_in_the_fight() -> void:
	var tally := AbilityEffectTally.new()
	tally.add_cooldown_reduction(90.0)
	var limits := UpgradeLimits.new()
	limits.min_cooldown_multiplier = 0.25

	var lines := _texts(_config().build_lines(_character(), tally, 1.0, limits))

	assert_true(lines.has("Abklingzeit (Upgrades): −75 %"), str(lines))
