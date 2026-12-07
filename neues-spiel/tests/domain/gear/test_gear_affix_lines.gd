extends GutTest
## `GearAffixLines`: die Zeilen eines Stücks für jede Anzeige (Infokasten, Detail-Fenster). Eine
## Zeile zeigt vorne den Wert, der wirkt (Wurf mal Qualität), dahinter Tier, den Bereich des Wurfs
## und ab Gut den Aufschlag (Daniel 07.12.); der Grundwert nimmt den Bereich mal
## `base_value_factor`, damit Wurf und Bereich immer passen.
##
## Erwartung von Hand aus `gear_affix_config.tres` (PRD Item-Affixe 4.4):
## Leben T2 = 30–39, Schritt 1; als Grundwert 45–58,5 → 45–59.
## Krit-Chance T4 = 2,4–3,6 %, Schritt 0,1 %. Frostschaden T5 = 4–7 %, Schritt 0,1.

const CONFIG_PATH: String = "res://src/config/gear/gear_affix_config.tres"

var config: GearAffixConfig


func before_all() -> void:
	config = load(CONFIG_PATH) as GearAffixConfig


func _piece(base: RolledAffix, affixes: Array[RolledAffix]) -> ItemAffixes:
	return ItemAffixes.create(base, affixes, 0, "crypt")


func test_the_base_value_comes_first_and_uses_the_base_range() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"life", 2, 0.5), [RolledAffix.create(&"barrier", 6, 0.0)]),
		config
	)

	assert_eq(lines.size(), 2)
	assert_true(lines[0].is_base_value)
	assert_false(lines[1].is_base_value)
	# 30 + 9 × 0,5 = 34,5; × 1,5 = 51,75 → 52. Bereich 45–58,5 → 45–59.
	assert_eq(lines[0].text, "Leben +52")
	assert_eq(lines[0].tier_text, "(T2, 45–59)")


func test_an_affix_row_shows_value_tier_and_range() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"barrier", 6, 0.0), [RolledAffix.create(&"life", 2, 0.1)]),
		config
	)

	# 30 + 9 × 0,1 = 30,9 → 31.
	assert_eq(lines[1].text, "Leben +31")
	assert_eq(lines[1].tier_text, "(T2, 30–39)")
	assert_eq(lines[1].tier, 2)
	assert_false(lines[1].is_effect)


func test_a_percent_stat_shows_percent_and_its_range_in_percent() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"life", 6, 0.0), [RolledAffix.create(&"crit_chance", 4, 0.6)]),
		config
	)

	# 2,4 % + 1,2 % × 0,6 = 3,12 % → 3,1 %.
	assert_eq(lines[1].text, "Kritische Trefferchance +3,1 %")
	assert_eq(lines[1].tier_text, "(T4, 2,4–3,6)")


## Angriffsschaden in Prozent des Grundschadens (Daniel 07.12.): T1 = 0,12–0,15 → „12–15“, Wurf
## 0 = 0,12 → „+12 %“.
func test_attack_damage_shows_percent_and_its_range_in_percent() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"life", 6, 0.0), [RolledAffix.create(&"attack_damage", 1, 0.0)]),
		config
	)

	assert_eq(lines[1].text, "Angriffsschaden +12 %")
	assert_eq(lines[1].tier_text, "(T1, 12–15)")


func test_an_effect_affix_is_a_sentence() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"life", 6, 0.0), [RolledAffix.create(&"frost_damage", 5, 0.5)]),
		config
	)

	assert_eq(lines[1].text, "+5,5 % Frostschaden")
	assert_eq(lines[1].tier_text, "(T5, 4–7)")
	assert_true(lines[1].is_effect)


func test_a_count_affix_has_no_tier_and_no_range() -> void:
	var lines := GearAffixLines.build(
		_piece(
			RolledAffix.create(&"crit_chance", 6, 0.0),
			[RolledAffix.create(&"extra_projectile", RolledAffix.NO_TIER, 0.0)]
		),
		config
	)

	assert_eq(lines[1].text, "+1 Geschoss")
	assert_eq(lines[1].tier_text, "")
	assert_true(lines[1].is_effect)


func test_more_than_one_takes_the_plural() -> void:
	var extra_projectile := config.get_affix(&"extra_projectile")

	assert_eq(GearAffixLines.describe_value(extra_projectile, 1.0, config), "+1 Geschoss")
	assert_eq(GearAffixLines.describe_value(extra_projectile, 2.0, config), "+2 Geschosse")
	assert_eq(
		GearAffixLines.describe_value(config.get_affix(&"extra_pierce"), 2.0, config),
		"+2 Durchschläge"
	)


func test_each_tier_has_its_own_colour_from_the_config() -> void:
	var lines := GearAffixLines.build(
		_piece(RolledAffix.create(&"life", 1, 0.0), [RolledAffix.create(&"barrier", 6, 0.0)]),
		config
	)

	assert_eq(lines[0].tier_color, config.get_tier_color(1))
	assert_eq(lines[1].tier_color, config.get_tier_color(6))
	assert_ne(config.get_tier_color(1), config.get_tier_color(6))


## Ein Meisterwerk (+20 %, Daniel 07.12.): Vorne steht der Wert, der wirkt (Wurf mal Qualität),
## in der Klammer der Bereich des Wurfs und der Aufschlag. Leben T2 Wurf 0,1 = 31 → 31 × 1,2 = 37,2;
## Frostschaden T5 Wurf 0,5 = 5,5 % → 6,6 %.
func test_a_masterwork_shows_the_value_with_quality_and_names_the_bonus() -> void:
	var piece := _piece(
		RolledAffix.create(&"barrier", 6, 0.0),
		[RolledAffix.create(&"life", 2, 0.1), RolledAffix.create(&"frost_damage", 5, 0.5)]
	)

	var lines := GearAffixLines.build(piece, config, 1.2)

	assert_eq(lines[1].text, "Leben +37,2")
	assert_eq(lines[1].tier_text, "(T2, 30–39 · +20 % Qualität)")
	assert_almost_eq(lines[1].roll_value, 31.0, 0.001)
	assert_almost_eq(lines[1].value, 37.2, 0.001)
	assert_eq(lines[2].text, "+6,6 % Frostschaden")
	assert_eq(lines[2].tier_text, "(T5, 4–7 · +20 % Qualität)")


## Normal (Faktor 1): kein Aufschlag, keine Erwähnung der Qualität.
func test_a_normal_piece_names_no_quality() -> void:
	var piece := _piece(RolledAffix.create(&"life", 2, 0.1), [])

	var lines := GearAffixLines.build(piece, config, 1.0)

	assert_eq(lines[0].tier_text, "(T2, 45–59)")
	assert_eq(lines[0].value, lines[0].roll_value)


## Eine Stückzahl bleibt ganz: Die Qualität ändert „+1 Geschoss“ nicht (wie im Kampf,
## `GearAffixEffects`).
func test_a_count_affix_ignores_quality() -> void:
	var piece := _piece(
		RolledAffix.create(&"crit_chance", 6, 0.0),
		[RolledAffix.create(&"extra_projectile", RolledAffix.NO_TIER, 0.0)]
	)

	var lines := GearAffixLines.build(piece, config, 1.3)

	assert_eq(lines[1].text, "+1 Geschoss")
	assert_eq(lines[1].tier_text, "")


## Rahmenbonus nur auf Leben (wie ein Rahmen vom Typ Leben, `FrameBonusResult.get_stat_bonus`).
func _life_frame_bonus(bonus: float) -> StatBlock:
	var frame_bonus := StatBlock.new()
	frame_bonus.set_value(Stats.StatKey.MAX_HP, bonus)
	return frame_bonus


## Im Rahmen (Daniel 07.12.): Vorne steht der Wert, der wirkt, mit dem Rahmen (wie
## `StatCalculator.scale_item_stats`), die Klammer nennt den Aufschlag des Rahmens. Leben T2 Wurf
## 0,1 = 31; +25 % Rahmen: 31 × 1,25 = 38,75.
func test_a_framed_stat_row_shows_the_value_with_the_frame_and_names_it() -> void:
	var piece := _piece(
		RolledAffix.create(&"barrier", 6, 0.0), [RolledAffix.create(&"life", 2, 0.1)]
	)

	var lines := GearAffixLines.build(piece, config, 1.0, _life_frame_bonus(0.25))

	assert_eq(lines[1].text, "Leben +38,75")
	assert_eq(lines[1].tier_text, "(T2, 30–39 · +25 % Rahmen)")
	assert_almost_eq(lines[1].roll_value, 31.0, 0.001)
	assert_almost_eq(lines[1].value, 38.75, 0.001)


## Qualität und Rahmen zusammen: 31 × 1,2 × 1,15 = 42,78; beide Aufschläge in der Klammer.
func test_quality_and_frame_are_both_named() -> void:
	var piece := _piece(
		RolledAffix.create(&"barrier", 6, 0.0), [RolledAffix.create(&"life", 2, 0.1)]
	)

	var lines := GearAffixLines.build(piece, config, 1.2, _life_frame_bonus(0.15))

	assert_eq(lines[1].text, "Leben +42,78")
	assert_eq(lines[1].tier_text, "(T2, 30–39 · +20 % Qualität · +15 % Rahmen)")
	assert_almost_eq(lines[1].value, 42.78, 0.001)


## Der Rahmen verstärkt nur Charakterwerte seines Typs: Ein Effekt-Affix und ein anderer Wert
## (Barriere) bleiben ohne Rahmen. Frostschaden T5 Wurf 0,5 = 5,5 % × 1,2 = 6,6 %.
func test_effect_rows_and_other_stats_get_no_frame() -> void:
	var piece := _piece(
		RolledAffix.create(&"barrier", 6, 0.0),
		[RolledAffix.create(&"life", 2, 0.1), RolledAffix.create(&"frost_damage", 5, 0.5)]
	)

	var lines := GearAffixLines.build(piece, config, 1.2, _life_frame_bonus(0.15))

	assert_false(lines[0].tier_text.contains("Rahmen"), lines[0].tier_text)
	assert_almost_eq(lines[0].value, lines[0].roll_value * 1.2, 0.001)
	assert_eq(lines[2].text, "+6,6 % Frostschaden")
	assert_eq(lines[2].tier_text, "(T5, 4–7 · +20 % Qualität)")


## Ein Rahmenbonus von 0 (oder keiner) nennt keinen Rahmen.
func test_a_zero_frame_bonus_names_no_frame() -> void:
	var piece := _piece(RolledAffix.create(&"life", 2, 0.1), [])

	var lines := GearAffixLines.build(piece, config, 1.0, _life_frame_bonus(0.0))

	assert_eq(lines[0].tier_text, "(T2, 45–59)")


func test_every_roll_of_every_affix_lies_inside_its_shown_range() -> void:
	for affix in config.affixes:
		if not affix.has_tiers():
			continue
		for tier in range(1, GearAffixDef.TIER_COUNT + 1):
			for step in 11:
				var rolled := RolledAffix.create(affix.id, tier, step / 10.0)
				for is_base_value: bool in [false, true]:
					var line := GearAffixLines.build_line(rolled, is_base_value, config)
					assert_between(
						line.roll_value,
						line.range_min,
						line.range_max,
						"%s T%d %s" % [affix.id, tier, is_base_value]
					)
