extends GutTest
## `GearAffixLines`: die Zeilen eines Stücks für jede Anzeige (Infokasten, Detail-Fenster). Eine
## Zeile zeigt den rohen Wurf mit Tier und dem Bereich dieses Tiers (Etappe 10, NOTES); der
## Grundwert nimmt den Bereich mal `base_value_factor`, damit Wert und Bereich immer passen. Die
## Qualität steckt nicht in der Zeile, sie hat ihre eigene Zeile im Infokasten.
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


## Ein Stück in Qualität Gut (+5 %): Die Zeile zeigt den rohen Wurf, und der liegt im gezeigten
## Bereich. Mit der Qualität eingerechnet läge der beste Wurf darüber; deshalb bleibt sie draußen.
func test_a_good_piece_shows_a_value_inside_its_range() -> void:
	var piece := _piece(
		RolledAffix.create(&"life", 2, 1.0), [RolledAffix.create(&"life_regen", 3, 1.0)]
	)
	var good_factor := (
		(load("res://src/config/crafting/quality_config.tres") as QualityConfig)
		. get_stat_factor(ItemQuality.Tier.GOOD)
	)

	for line in GearAffixLines.build(piece, config):
		assert_between(line.value, line.range_min, line.range_max, line.text)
		assert_gt(line.value * good_factor, line.range_max, "mit Qualität außerhalb")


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
						line.value,
						line.range_min,
						line.range_max,
						"%s T%d %s" % [affix.id, tier, is_base_value]
					)
