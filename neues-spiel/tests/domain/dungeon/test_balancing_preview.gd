extends GutTest

# Neu (PRD_Dungeon_Skalierung 14.5 und Akzeptanzkriterium 26): Die Balancing-Vorschau rechnet jede
# Spalte mit den Funktionen des Spiels (Stufen, Zeit, Elite, Director, Empfehlung, Treffer) und
# exportiert dieselbe Tabelle als CSV.

const TOLERANCE: float = 0.001

var _content: DungeonContent
var _game_content: GameContent
var _reference: FinalStats
var _dungeon: DungeonDef
var _ui: BalancingUiConfig
var _dungeon_ui: DungeonUiConfig


func before_all() -> void:
	_game_content = SaveFixture.load_content()
	_content = _game_content.dungeon
	# Die Krypta ohne Obergrenze: Die Tests prüfen die Kurven über viele Stufen (die echte hat 4).
	_dungeon = _content.get_dungeon("crypt").duplicate() as DungeonDef
	_dungeon.max_tier = 0
	_ui = _content.balancing_ui
	_dungeon_ui = load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig
	_reference = CharacterStats.compute_final_stats([], _game_content)


func _rows(from_tier: int, to_tier: int, minute: float = 0.0) -> Array[BalancingRow]:
	return BalancingPreview.build_rows(
		_content,
		_dungeon,
		"skeleton_melee",
		from_tier,
		to_tier,
		minute,
		_reference,
		_reference,
		_game_content.character_config
	)


func test_there_is_one_row_per_tier_of_the_range() -> void:
	var rows := _rows(1, 50)

	assert_eq(rows.size(), 50)
	assert_eq(rows[0].tier, 1)
	assert_eq(rows[49].tier, 50)


func test_tiers_the_dungeon_does_not_have_are_left_out() -> void:
	var limited := DungeonConfigFixture.build_dungeon("limited")
	limited.min_tier = 3
	limited.max_tier = 5
	var rows := BalancingPreview.build_rows(
		_content,
		limited,
		"skeleton_melee",
		1,
		10,
		0.0,
		_reference,
		_reference,
		_game_content.character_config
	)

	assert_eq(rows.size(), 3)
	assert_eq(rows[0].tier, 3)
	assert_eq(rows[2].tier, 5)


func test_tier_one_is_the_base_of_the_enemy() -> void:
	var skeleton := _content.get_enemy("skeleton_melee") as MeleeEnemyDef
	var row := _rows(1, 1)[0]

	assert_eq(row.hp, skeleton.hp)
	assert_eq(row.damage, skeleton.contact_damage)
	assert_eq(row.move_speed, skeleton.move_speed_px)


func test_hp_and_damage_follow_the_tier_curves() -> void:
	var skeleton := _content.get_enemy("skeleton_melee") as MeleeEnemyDef
	var row := _rows(10, 10)[0]

	assert_almost_eq(row.hp, skeleton.hp * pow(1.3, 9.0), TOLERANCE)
	assert_almost_eq(row.damage, skeleton.contact_damage * pow(1.13, 9.0), TOLERANCE)


func test_the_elite_hp_is_four_times_the_normal_hp() -> void:
	var row := _rows(5, 5)[0]

	assert_almost_eq(row.elite_hp, row.hp * 4.0, TOLERANCE)


func test_the_minute_changes_the_values_of_a_dungeon_with_time_scaling() -> void:
	var timed := DungeonConfigFixture.build_dungeon("timed")
	var start := (
		BalancingPreview
		. build_rows(
			_content,
			timed,
			"skeleton_melee",
			1,
			1,
			0.0,
			_reference,
			_reference,
			_game_content.character_config
		)[0]
	)
	var later := (
		BalancingPreview
		. build_rows(
			_content,
			timed,
			"skeleton_melee",
			1,
			1,
			5.0,
			_reference,
			_reference,
			_game_content.character_config
		)[0]
	)

	assert_almost_eq(later.hp, start.hp * 2.25, TOLERANCE, "+25 % je Minute")


func test_the_crypt_gets_harder_over_time_only_from_tier_2() -> void:
	assert_eq(_rows(1, 1, 5.0)[0].hp, _rows(1, 1, 0.0)[0].hp)
	assert_almost_eq(_rows(2, 2, 5.0)[0].hp, _rows(2, 2, 0.0)[0].hp * 1.5, TOLERANCE)
	assert_almost_eq(_rows(3, 3, 5.0)[0].hp, _rows(3, 3, 0.0)[0].hp * 2.25, TOLERANCE)


func test_credits_and_elite_chance_come_for_the_configured_minutes() -> void:
	var row := _rows(1, 1)[0]

	assert_eq(row.credits_per_second.size(), _ui.credit_minutes.size())
	assert_eq(row.elite_chances.size(), _ui.elite_chance_minutes.size())
	assert_almost_eq(row.credits_per_second[0], 1.2, TOLERANCE, "Minute 0: Grundrate")
	assert_almost_eq(row.credits_per_second[2], 1.2 * (1.0 + 0.35 * 5.0), TOLERANCE, "Minute 5")
	assert_almost_eq(row.elite_chances[0], 0.02, TOLERANCE)
	assert_almost_eq(row.elite_chances[1], 0.02 * (1.0 + 0.25 * 5.0), TOLERANCE)


func test_the_recommended_power_and_the_rating_match_the_assessment() -> void:
	var row := _rows(10, 10)[0]
	var assessment := TierAssessment.assess(
		_content, _dungeon, 10, _reference, _reference, _game_content.character_config
	)

	assert_eq(row.recommended_power, assessment.recommended_power)
	assert_eq(row.rating, assessment.rating)
	assert_gt(row.recommended_power, 100.0)


func test_hits_to_kill_and_hits_to_death_are_hp_and_life_over_damage() -> void:
	var row := _rows(1, 1)[0]
	var hit := PlayerPower.get_expected_hit_damage(
		_reference, _content.abilities.fireball, _game_content.character_config
	)

	assert_almost_eq(row.hits_to_kill, row.hp / hit, TOLERANCE)
	assert_almost_eq(row.hits_to_death, _reference.max_hp.total / row.damage, TOLERANCE)


func test_a_stronger_character_needs_fewer_hits_and_is_rated_higher() -> void:
	var strong := CharacterStats.compute_final_stats([], _game_content)
	strong.attack_damage.total = _reference.attack_damage.total * 4.0
	strong.max_hp.total = _reference.max_hp.total * 4.0
	var weak_row := _rows(10, 10)[0]

	var strong_row := (
		BalancingPreview
		. build_rows(
			_content,
			_dungeon,
			"skeleton_melee",
			10,
			10,
			0.0,
			strong,
			_reference,
			_game_content.character_config
		)[0]
	)

	assert_lt(strong_row.hits_to_kill, weak_row.hits_to_kill)
	assert_gt(strong_row.hits_to_death, weak_row.hits_to_death)
	assert_gte(strong_row.rating, weak_row.rating)


func test_the_tooltip_names_the_factors_and_the_level_that_set_them() -> void:
	var timed := DungeonConfigFixture.build_dungeon("timed")
	var row := (
		BalancingPreview
		. build_rows(
			_content,
			timed,
			"skeleton_melee",
			3,
			3,
			2.0,
			_reference,
			_reference,
			_game_content.character_config
		)[0]
	)

	assert_string_contains(row.hp_tooltip, "Stufe: x%s (global)" % _ui.format_number(pow(1.3, 2.0)))
	assert_string_contains(row.hp_tooltip, "Zeit: x%s (global)" % _ui.format_number(1.5))


func test_the_tooltip_shows_the_tier_level_for_the_crypts_time_override() -> void:
	var row := _rows(1, 1)[0]

	assert_string_contains(row.hp_tooltip, "Zeit: x1,00 (Stufe)")
	assert_string_contains(row.hp_tooltip, "(global)")


func test_the_other_archetypes_show_their_hit_damage() -> void:
	var archer := _content.get_enemy("goblin_ranged") as RangedEnemyDef
	var mage := _content.get_enemy("cultist_mage") as MageEnemyDef

	assert_eq(archer.get_hit_damage(), archer.arrow_damage)
	assert_eq(mage.get_hit_damage(), mage.laser_damage)


func test_the_cells_match_the_headers_in_number_and_use_the_comma() -> void:
	var row := _rows(2, 2)[0]
	var cells := row.to_cells(_ui, _dungeon_ui)

	assert_eq(cells.size(), BalancingRow.get_headers(_ui).size())
	assert_eq(cells[0], "2")
	assert_true(cells[1].contains(","), "deutsches Dezimaltrennzeichen")
	assert_eq(cells[cells.size() - 1], _dungeon_ui.get_rating_text(row.rating))


func test_the_csv_has_a_header_and_one_line_per_tier_with_the_same_cells() -> void:
	var rows := _rows(1, 3)

	var lines := BalancingCsv.build(rows, _ui, _dungeon_ui).strip_edges().split("\n")

	assert_eq(lines.size(), 4)
	assert_eq(lines[0], ";".join(BalancingRow.get_headers(_ui)))
	assert_eq(lines[2], ";".join(rows[1].to_cells(_ui, _dungeon_ui)))
	assert_eq(lines[1].split(";").size(), BalancingRow.get_headers(_ui).size())


func test_a_cell_with_the_separator_or_a_quote_is_quoted() -> void:
	var ui := BalancingUiConfig.new()
	ui.credit_minutes = [0.0] as Array[float]
	ui.elite_chance_minutes = [0.0] as Array[float]
	ui.column_tier = 'Stufe; "x"'

	var csv_text := BalancingCsv.build([] as Array[BalancingRow], ui, _dungeon_ui)

	assert_true(csv_text.begins_with('"Stufe; ""x""";'))


func test_the_config_is_valid_and_checks_its_values() -> void:
	assert_eq(_ui.validate(), [] as Array[String])
	var broken := _ui.duplicate_deep() as BalancingUiConfig
	broken.csv_separator = ","
	broken.decimal_separator = ","
	broken.origin_names = ["a"] as Array[String]
	broken.credit_minutes = [] as Array[float]
	broken.default_to_tier = 0
	broken.export_done_format = "fertig"
	var problems := " ".join(broken.validate())

	for expected_part: String in [
		"verschieden", "origin_names", "credit_minutes", "default_from_tier", "path"
	]:
		assert_string_contains(problems, expected_part)


func test_the_exporter_writes_the_file_and_reports_a_failure() -> void:
	var exporter := BalancingCsvExporter.new()
	exporter.directory_path = "user://"
	var outcome := exporter.write("balancing_test_export.csv", "a;b\n")

	assert_true(outcome.is_ok)
	assert_eq(FileAccess.get_file_as_string("user://balancing_test_export.csv"), "a;b\n")
	DirAccess.remove_absolute("user://balancing_test_export.csv")

	exporter.directory_path = "user://does_not_exist_folder/deeper"
	var failure := exporter.write("x.csv", "x")
	assert_push_error(ErrorCodes.BALANCING_EXPORT_FAILED)
	assert_false(failure.is_ok)
	assert_eq(failure.code, ErrorCodes.BALANCING_EXPORT_FAILED)
