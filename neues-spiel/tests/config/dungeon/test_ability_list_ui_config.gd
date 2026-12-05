extends GutTest

# Neu, ohne TS-Vorlage (Regel 8): Der Config-Test lädt alle `.tres` der Klasse und ruft `validate()`
# auf; dazu die Prüfungen der Vorlagen, Maße und Beschreibungen.

const CONFIG_DIRECTORY: String = "res://src/config"


func _build_valid_config() -> AbilityListUiConfig:
	var config := AbilityListUiConfig.new()
	config.fireball = _display("Feuerball")
	config.firewave = _display("Feuerwelle")
	config.flame_cloak = _display("Flammenmantel")
	config.meteor_shower = _display("Meteorschauer")
	config.firestorm = _display("Feuersturm")
	config.ember_quake = _display("Glutbeben")
	config.world_blaze = _display("Weltenbrand")
	config.chain_lightning = _display("Kettenblitz")
	config.pulse = _display("Pulsschlag")
	config.frost_lance = _display("Frostlanze")
	config.ember_beam = _display("Glutstrahl")
	config.ember_spirits = _display("Glutgeister")
	config.rune_mine = _display("Runenmine")
	return config


func _display(display_name: String) -> AbilityDisplay:
	var display := AbilityDisplay.new()
	display.display_name = display_name
	display.description = "Beschreibung"
	display.upgrade_hint = "Schaden: Glühende Macht"
	return display


func test_all_ability_list_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, AbilityListUiConfig)

	assert_gt(all_configs.size(), 0, "Keine AbilityListUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as AbilityListUiConfig).validate(), [] as Array[String], config.resource_path
		)


func test_a_valid_config_has_no_problems() -> void:
	assert_eq(_build_valid_config().validate(), [] as Array[String])


func test_every_ability_has_its_own_display() -> void:
	var config := _build_valid_config()

	assert_eq(config.get_display(DungeonAbility.Id.FIREBALL).display_name, "Feuerball")
	assert_eq(config.get_display(DungeonAbility.Id.FIREWAVE).display_name, "Feuerwelle")
	assert_eq(config.get_display(DungeonAbility.Id.FLAME_CLOAK).display_name, "Flammenmantel")
	assert_eq(config.get_display(DungeonAbility.Id.METEOR_SHOWER).display_name, "Meteorschauer")


func _load_real_config() -> AbilityListUiConfig:
	return load("res://src/config/dungeon/ability_list_ui_config.tres") as AbilityListUiConfig


func test_the_real_config_names_all_four_abilities() -> void:
	var config := _load_real_config()
	if config == null:
		return

	for ability_id: DungeonAbility.Id in DungeonAbility.Id.values():
		assert_false(config.get_display(ability_id).display_name.is_empty())


func test_a_missing_display_is_reported() -> void:
	var config := _build_valid_config()
	config.flame_cloak = null

	assert_string_contains(" ".join(config.validate()), "flame_cloak fehlt")


func test_a_broken_display_is_reported_with_its_name() -> void:
	var config := _build_valid_config()
	config.fireball.description = ""

	assert_string_contains(" ".join(config.validate()), "fireball: description")


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var config := _build_valid_config()
	config.explosion_format = "Explosionsradius {radius}"

	assert_string_contains(" ".join(config.validate()), "{percent}")


func test_bad_sizes_are_rejected() -> void:
	var config := _build_valid_config()
	config.icon_size_px = 0
	config.entry_gap_px = -1

	var problems := " ".join(config.validate())
	assert_string_contains(problems, "icon_size_px")
	assert_string_contains(problems, "entry_gap_px")


func _fireball_info() -> AbilityInfo:
	var plans: Array[AbilityProjectilePlan] = [
		AbilityProjectilePlan.create(0.0, 1.0), AbilityProjectilePlan.create(30.0, 1.0)
	]
	var stats := EffectiveAbilityStats.create(
		12.5, 2500.0, 750.0, 700.0, 0.25, 1.5, 0.1, plans, 2, 80.0, 0.5
	)
	return AbilityInfo.from_fireball(stats, AbilityCooldown.new())


func test_the_entry_lines_show_cooldown_damage_and_radius_with_german_numbers() -> void:
	var config := _build_valid_config()
	var info := _fireball_info()

	assert_eq(config.format_cooldown(info), "Abklingzeit 2,5 s")
	assert_eq(config.format_damage(info), "Schaden 12,5")
	assert_eq(config.format_radius(info), "AOE-Radius 80")


func test_an_ability_with_a_pulse_shows_aura_damage_and_the_pulse_values() -> void:
	var config := _build_valid_config()
	var info := _fireball_info()
	info.damage = 12.5
	info.pulse_damage = 40.0
	info.pulse_radius_px = 350.0

	var lines := config.build_detail_lines(info)

	assert_true(lines.has("Aura-Schaden 12,5"), str(lines))
	assert_true(lines.has("Puls-Schaden 40"), str(lines))
	assert_true(lines.has("Puls-AOE-Radius 350"), str(lines))


func test_an_ability_with_vulnerability_shows_the_percent() -> void:
	var config := _build_valid_config()
	var info := _fireball_info()
	info.vulnerability_percent = 15.0

	assert_true(config.build_detail_lines(info).has("Gegner im Wirbel: +15 % Schaden"))


func test_an_ability_without_vulnerability_shows_no_such_line() -> void:
	var lines := _build_valid_config().build_detail_lines(_fireball_info())

	assert_false(" ".join(lines).contains("Wirbel"), str(lines))


func test_an_ability_without_radius_has_an_empty_radius_line() -> void:
	var config := _build_valid_config()
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		5.0, 500.0, 750.0, 700.0, 0.0, 1.0, 0.0, plans, 0, 0.0, 0.0
	)

	var info := AbilityInfo.from_fireball(stats, AbilityCooldown.new())

	assert_eq(config.format_radius(info), "")


func test_the_flame_cloak_shows_its_tick_interval_instead_of_a_cooldown() -> void:
	var config := _build_valid_config()
	var stats := FlameCloakStats.new()
	stats.tick_interval_ms = 500.0

	var info := AbilityInfo.from_flame_cloak(stats, AbilityCooldown.new())

	assert_eq(config.format_cooldown(info), "Alle 0,5 s")


func test_the_detail_lines_list_every_value_of_the_fireball() -> void:
	var lines := _build_valid_config().build_detail_lines(_fireball_info())

	assert_eq(
		lines,
		PackedStringArray(
			[
				"Schaden 12,5",
				"Abklingzeit 2,5 s",
				"Krit-Chance 25 %",
				"Krit-Schaden ×1,5",
				"Reichweite 750",
				"Projektile 2",
				"Durchschlag 2 weitere Gegner",
				"Explosionsradius 80, 50 % Schaden",
			]
		)
	)


func test_the_detail_lines_of_the_meteor_shower_have_radius_and_strikes_but_no_range() -> void:
	var stats := MeteorShowerStats.new()
	stats.damage_per_strike = 30.0
	stats.spawn_interval_ms = 6000.0
	stats.radius_px = 120.0
	stats.strikes_per_spawn = 4
	stats.crit_chance = 0.0
	stats.crit_damage = 2.0

	var lines := _build_valid_config().build_detail_lines(
		AbilityInfo.from_meteor_shower(stats, AbilityCooldown.new())
	)

	assert_true(lines.has("AOE-Radius 120"))
	assert_true(lines.has("Meteore je Schauer 4"))
	assert_false(" ".join(lines).contains("Reichweite"))


# PRD Kettenblitz/Pulsschlag, Etappe 5: Kettenblitz und Pulsschlag haben Name, Beschreibung und
# Farbe in der Leiste (nicht mehr der Rückfall auf den Meteorschauer); die Sprünge stehen im
# Infokasten.
func test_the_start_spells_have_their_own_display_and_lines() -> void:
	var config := _load_real_config()
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		8.0, 900.0, 520.0, 700.0, 0.1, 1.5, 0.0, plans, 0, 0.0, 0.0
	)
	var info := AbilityInfo.from_chain_lightning(stats, AbilityCooldown.new(), 3)

	assert_eq(config.get_display(DungeonAbility.Id.CHAIN_LIGHTNING).display_name, "Kettenblitz")
	assert_eq(config.get_display(DungeonAbility.Id.PULSE).display_name, "Pulsschlag")
	assert_has(config.build_detail_lines(info), config.jumps_format.format({"count": "3"}))


# Wunsch von Daniel, 05.12.2026: Durchschlag und Sprünge passen zur Zahl.
func test_one_pierce_and_one_jump_are_singular() -> void:
	var config := _load_real_config()
	var info := _fireball_info()
	info.pierce_hit_limit = 1
	info.jump_count = 1
	var lines := config.build_detail_lines(info)
	assert_has(lines, "Durchschlag 1 weiterer Gegner")
	assert_has(lines, "Springt zu 1 weiteren Gegner")

	info.jump_count = 3
	assert_has(config.build_detail_lines(info), "Springt zu 3 weiteren Gegnern")


# PRD Kettenblitz/Pulsschlag 8, Etappe 10: die neuen Begriffe als Zeile mit „i“, und das Element
# nennt den Kettenblitz als Blitz (nicht mehr „alles ist Feuer“).
func test_the_terms_of_the_new_spells_and_runes_are_there() -> void:
	var config := _load_real_config()
	var by_term: Dictionary[String, StatTermDef] = {}
	for term in config.terms:
		by_term[term.term] = term

	for term_name: String in ["Start-Zauber", "Kette", "Sprung", "Tausch-Rune"]:
		assert_true(by_term.has(term_name), term_name)
	assert_string_contains(by_term["Element"].affected_abilities, "Kettenblitz: Blitz")


# PRD Zauber, Auslöser, Runenwörter 7, Etappe 8: die Begriffe der Tags Kanal, Begleiter und Falle
# und das Aufheizen, je mit dem Zauber, den sie betreffen; die Tags tragen die Akzentfarbe ihres
# Zaubers.
# Element nennt die Frostlanze als Frost, der Start-Zauber zählt keine feste Liste mehr auf.
func test_the_terms_of_block_a_are_there() -> void:
	var config := _load_real_config()
	var by_term: Dictionary[String, StatTermDef] = {}
	for term in config.terms:
		by_term[term.term] = term
	var accent_by_name: Dictionary[String, Color] = {}
	for skill_rune in SaveFixture.load_content().runes.skill_runes:
		accent_by_name[skill_rune.display_name] = skill_rune.accent_color

	var spell_by_term := {
		"Kanal": "Glutstrahl",
		"Aufheizen": "Glutstrahl",
		"Begleiter": "Glutgeister",
		"Falle": "Runenmine"
	}
	for term_name: String in spell_by_term:
		assert_true(by_term.has(term_name), term_name)
		if not by_term.has(term_name):
			continue
		assert_eq(by_term[term_name].validate(), [] as Array[String], term_name)
		assert_string_contains(by_term[term_name].affected_abilities, spell_by_term[term_name])
	for tag_term: String in ["Kanal", "Begleiter", "Falle"]:
		if by_term.has(tag_term):
			assert_eq(by_term[tag_term].color, accent_by_name[spell_by_term[tag_term]], tag_term)
	assert_string_contains(by_term["Begleiter"].explanation, "Kunstwerke")
	assert_string_contains(by_term["Begleiter"].boosted_by, "Herdenführer")
	assert_string_contains(by_term["Element"].affected_abilities, "Frostlanze: Frost")
	assert_string_contains(by_term["Start-Zauber"].affected_abilities, "Fertigkeits-Rune")
	# Die Frostlanze fliegt mit den Geschossen des Feuerballs und füllt doppelte Kälte.
	for projectile_term: String in ["Projektile", "Durchschlag"]:
		assert_string_contains(by_term[projectile_term].affected_abilities, "Frostlanze")
	for frost_term: String in ["Unterkühlung", "Einfrieren", "Frostleiste"]:
		assert_string_contains(by_term[frost_term].boosted_by, "Frostlanze")
