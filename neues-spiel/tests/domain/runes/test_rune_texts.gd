extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.7, Etappe 4): was Runen und Stab dem Spieler über sich sagen
# (`RuneTexts`). Die Zahlen kommen aus der Runen-Config (PRD 5.4), die Wortlaute aus der
# `RuneUiConfig` (`RuneCatalog.ui`).

var _content: GameContent
var _ui: RuneUiConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_ui = _content.runes.ui


func _level_text(rune_id: StringName, level: int) -> String:
	return RuneTexts.describe_level(_content.runes.get_support_rune(rune_id), level, _ui)


## Der Preis-Teil einer Stufenzeile, aus der Config (Etappe 9 hat die Preise eingestellt).
func _price_text(rune_id: StringName, level: int) -> String:
	var cost := _content.runes.get_support_rune(rune_id).get_damage_cost_percent(level)
	return " · Preis: −%d %% Schaden" % roundi(cost)


## „+N %“ aus dem Produkt der gemessenen Faktoren dieser Runen (Kennung, Stufe).
func _dps_text(runes: Array) -> String:
	var factor := 1.0
	for rune: Array in runes:
		factor *= _content.runes.get_support_rune(rune[0]).get_power_dps_factor(rune[1])
	return "Schaden pro Sekunde: +%d %% gegenüber dem leeren Stab" % roundi((factor - 1.0) * 100.0)


func _loadout(staff_id: String, runes: Array) -> StaffLoadout:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	return (
		StaffLoadout.build(
			_content.get_item(staff_id) as StaffItemDef,
			ItemQuality.Tier.NORMAL,
			StaffRuneSet.create(&"fireball", supports),
			_content
		)
		as StaffLoadout
	)


func test_the_config_is_valid() -> void:
	assert_eq(_ui.validate(), [] as Array[String])


func test_a_rune_level_names_its_effect_and_its_price() -> void:
	assert_eq(
		_level_text(&"pierce", 2), "durchschlägt 2 weitere Gegner" + _price_text(&"pierce", 2)
	)
	assert_eq(
		_level_text(&"multi_projectile", 1),
		"+2 Geschosse im Fächer" + _price_text(&"multi_projectile", 1)
	)
	assert_eq(_level_text(&"fire_ring", 3), "+7 Geschosse im Ring · Preis: −45 % Schaden")
	assert_eq(
		_level_text(&"burst", 1),
		"Explosion beim Einschlag (Radius 60, 50 % Schaden)" + _price_text(&"burst", 1)
	)
	assert_eq(_level_text(&"swift_projectiles", 1), "+30 % Geschosstempo · +8 % Schaden")
	assert_eq(_level_text(&"heavy_ember", 3), "+60 % Schaden · Preis: +25 % Abklingzeit")
	assert_eq(_level_text(&"rapid_fire", 2), "−30 % Abklingzeit" + _price_text(&"rapid_fire", 2))


func test_the_item_lines_of_a_rune_list_every_level_and_mark_its_own() -> void:
	var item := _content.get_item("rune_pierce_2") as RuneItemDef

	var lines := RuneTexts.build_item_lines(item, _content, _ui)

	assert_eq(
		lines,
		(
			[
				"Unterstützungs-Rune · passt zu: Projektil",
				"Stufe 1: durchschlägt 1 weiteren Gegner" + _price_text(&"pierce", 1),
				"▶ Stufe 2: durchschlägt 2 weitere Gegner" + _price_text(&"pierce", 2),
				"Stufe 3: durchschlägt 3 weitere Gegner" + _price_text(&"pierce", 3),
				"Wirkt nur in einem Stab. 3 gleiche Runen werden beim Juwelier eine der nächsten Stufe.",
			]
			as Array[String]
		)
	)


func test_a_corrupted_piece_names_its_bonus_and_its_own_level() -> void:
	# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 6): „Verderbte Rune: <Name> (Stufe X) –
	# <Bonus>“; ohne Bonus nur der Name des Items. Die Zeilen nennen nur die eigene Stufe.
	var item := _content.get_item("corrupted_rune_pierce_4") as CorruptedRuneItemDef
	var with_bonus := CorruptedRune.create("corrupted-rune-0", &"pierce", 4, &"unleashed")
	var plain := CorruptedRune.create("corrupted-rune-1", &"pierce", 4)

	assert_eq(
		RuneTexts.describe_corrupted_name(item, with_bonus, _content),
		"Verderbte Rune: Durchbohren (Stufe 4) – Entfesselt"
	)
	assert_eq(
		RuneTexts.describe_corrupted_name(item, plain, _content),
		"Verderbte Rune: Durchbohren (Stufe 4)"
	)
	assert_eq(RuneTexts.describe_corrupted_name(item, null, _content), item.display_name)
	assert_eq(RuneTexts.find_bonus(with_bonus, _content).accent_color.a, 1.0)
	assert_eq(
		RuneTexts.build_corrupted_item_lines(item, _ui),
		(
			[
				"Unterstützungs-Rune · passt zu: Projektil",
				"Stufe 4: durchschlägt 4 weitere Gegner" + _price_text(&"pierce", 4),
			]
			as Array[String]
		)
	)


func test_an_unleashed_piece_names_no_price_and_explains_its_bonus_in_detail() -> void:
	# Fehler 05.12. (Daniel): Eine entfesselte Rune nannte im Infokasten weiter ihren Preis. Ihre
	# Stufenzeile sagt jetzt, dass er entfällt; die Zeilen für Alt erklären den Bonus und nennen den
	# erlassenen Preis.
	var item := _content.get_item("corrupted_rune_pierce_4") as CorruptedRuneItemDef
	var unleashed := _content.runes.corruption.get_bonus(&"unleashed")

	assert_eq(
		RuneTexts.build_corrupted_item_lines(item, _ui, unleashed),
		(
			[
				"Unterstützungs-Rune · passt zu: Projektil",
				"Stufe 4: durchschlägt 4 weitere Gegner · Preis: entfällt (Entfesselt)",
			]
			as Array[String]
		)
	)
	assert_eq(
		RuneTexts.build_corrupted_detail_lines(item.support_rune, item.level, unleashed, _content),
		(
			[
				"Entfesselt: " + unleashed.describe(),
				"Erlassener Preis:" + _price_text(&"pierce", 4).trim_prefix(" · Preis:"),
			]
			as Array[String]
		)
	)


func test_other_bonuses_keep_the_price_and_explain_themselves_in_detail() -> void:
	var item := _content.get_item("corrupted_rune_pierce_4") as CorruptedRuneItemDef
	var first_strike := _content.runes.corruption.get_bonus(&"first_strike")

	assert_eq(
		RuneTexts.build_corrupted_item_lines(item, _ui, first_strike),
		RuneTexts.build_corrupted_item_lines(item, _ui)
	)
	assert_eq(
		RuneTexts.build_corrupted_detail_lines(item.support_rune, 4, first_strike, _content),
		["Erstschlag: " + first_strike.describe()] as Array[String]
	)
	assert_eq(
		RuneTexts.build_corrupted_detail_lines(item.support_rune, 4, null, _content),
		[] as Array[String]
	)


func test_the_skill_rune_says_what_it_is() -> void:
	var item := _content.get_item("skill_rune_fireball") as RuneItemDef

	var lines := RuneTexts.build_item_lines(item, _content, _ui)

	assert_eq(lines[0], "Fertigkeits-Rune: bestimmt, was der Stab zaubert")
	assert_eq(lines.size(), 2)


func test_the_summary_says_what_the_staff_does_right_now() -> void:
	# Mehrfachprojektile 2 (+4) und Durchbohren 2: 5 Geschosse, 2 Gegner, 0,50 s (Feuerball der
	# Tests: 500 ms).
	var loadout := _loadout("deathknight_staff", [["multi_projectile", 2], ["pierce", 2]])
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		loadout.effects
	)

	assert_eq(
		RuneTexts.describe_summary(loadout, stats, _ui),
		"Feuerball: 5 Geschosse, durchschlägt 2 Gegner, Abklingzeit 0,50 s"
	)


func test_the_summary_of_an_empty_staff_is_short() -> void:
	var loadout := _loadout("novice_staff", [])
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect]
	)

	assert_eq(
		RuneTexts.describe_summary(loadout, stats, _ui), "Feuerball: 1 Geschoss, Abklingzeit 0,50 s"
	)


func test_the_dps_change_compares_with_the_empty_staff() -> void:
	# Das Produkt der gemessenen Faktoren der wirkenden Runen (rund 1,10 je Rune der Stufe 1 und
	# 1,28 je Rune der Stufe 3, PRD 9.2).
	assert_eq(
		RuneTexts.describe_dps_change(_loadout("novice_staff", [["pierce", 1]]), _ui),
		_dps_text([[&"pierce", 1]])
	)
	assert_eq(
		RuneTexts.describe_dps_change(
			_loadout("iron_staff_volley", [["pierce", 1], ["burst", 3]]), _ui
		),
		_dps_text([[&"pierce", 1], [&"burst", 3]])
	)
	assert_eq(RuneTexts.describe_dps_change(_loadout("novice_staff", []), _ui), "")


func test_the_staff_lines_name_slots_and_socketed_runes() -> void:
	var supports: Dictionary[int, SocketedRune] = {1: SocketedRune.create(&"pierce", 2)}
	var staff := _content.get_item("iron_staff_volley") as StaffItemDef

	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content, _ui
	)

	assert_eq(
		lines,
		(
			[
				"Angriffsschaden des Stabs: 100 %",
				"Runenplätze: 1 Fertigkeits-Rune, 2 Unterstützungs-Runen",
				"Fertigkeit: Feuerball",
				"Unterstützung: ◇ frei · ◆ Durchbohren (Stufe 2)",
			]
			as Array[String]
		)
	)


func test_a_staff_without_a_skill_rune_says_so() -> void:
	var staff := _content.get_item("novice_staff") as StaffItemDef

	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(), _content, _ui
	)

	assert_eq(lines[2], "Fertigkeit: ◇ keine (ohne sie startet kein Kampf)")


func test_the_pips_of_a_staff_show_its_filled_and_free_slots() -> void:
	var supports: Dictionary[int, SocketedRune] = {1: SocketedRune.create(&"pierce", 2)}
	var staff := _content.get_item("iron_staff_volley") as StaffItemDef

	var colors := RuneTexts.build_pip_colors(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
	)

	assert_eq(colors.size(), 3, "Fertigkeit und zwei Plätze")
	assert_eq(colors[0], _content.runes.get_skill_rune(&"fireball").accent_color)
	assert_eq(colors[1], SocketPips.FREE)
	assert_eq(colors[2], _content.runes.get_support_rune(&"pierce").accent_color)


func test_a_rune_in_the_mentor_staff_names_the_level_it_works_at() -> void:
	# Kupferstab des Lehrmeisters: Runen wirken eine Stufe höher (Wunsch von Daniel, 30.11.2026).
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 1)}
	var staff := _content.get_item("copper_staff") as StaffItemDef

	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content, _ui
	)

	assert_eq(lines[3], "Unterstützung: ◆ Schwere Glut (Stufe 1, wirkt als Stufe 2)")


func test_a_rune_of_the_highest_level_works_one_level_higher_in_the_mentor_staff() -> void:
	# PRD Barriere/Schwarzglut/Verderben 6.3: Der Lehrmeister hat keinen Deckel bei Stufe 3 mehr.
	var max_level := _content.runes.config.max_level
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"heavy_ember", max_level)
	}
	var staff := _content.get_item("copper_staff") as StaffItemDef

	var lines := RuneTexts.build_staff_lines(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content, _ui
	)

	assert_eq(lines[3], "Unterstützung: ◆ Schwere Glut (Stufe 3, wirkt als Stufe 4)")
	assert_eq(StaffLoadout.get_effective_level(staff, max_level, _content.runes.config), 4)


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 5: Der Infokasten einer Rune im Lager sagt, wenn sie mit
# der Fertigkeit des Stabs nicht wirkt, und warum; eine passende Rune bekommt keinen Hinweis.
func test_the_item_lines_say_when_a_rune_does_not_work_with_the_skill() -> void:
	var chain := _content.runes.get_skill_rune(&"chain_lightning")
	var pierce := _content.runes.get_item(RuneItemDef.support_item_id(&"pierce", 1))
	var heavy := _content.runes.get_item(RuneItemDef.support_item_id(&"heavy_ember", 1))

	var pierce_lines := RuneTexts.build_item_lines(pierce, _content, _ui, chain)

	assert_eq(pierce_lines[1], "Wirkt nicht mit Kettenblitz (braucht Projektil)")
	assert_false(
		"\n".join(RuneTexts.build_item_lines(heavy, _content, _ui, chain)).contains("Wirkt nicht")
	)
	assert_eq(
		RuneTexts.build_item_lines(pierce, _content, _ui),
		RuneTexts.build_item_lines(
			pierce, _content, _ui, _content.runes.get_skill_rune(&"fireball")
		)
	)


# Ohne Geschosse (Kettenblitz, Pulsschlag) nennt der Satz des Stabs nur die Abklingzeit.
func test_the_summary_of_a_spell_without_projectiles_has_no_projectile_count() -> void:
	var loadout := _loadout("novice_staff", [])
	var stats := AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect]
	)

	assert_eq(
		RuneTexts.describe_summary(loadout, stats, _ui, false), "Feuerball: Abklingzeit 0,50 s"
	)
