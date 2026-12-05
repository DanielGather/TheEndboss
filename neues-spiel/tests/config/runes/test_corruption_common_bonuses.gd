extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4 und 6.5, Etappe 7): Die neun gewöhnlichen Zusatzboni
# haben in der `rune_corruption_config.tres` ihre Unterklasse mit den Startwerten des PRD und
# unveränderter Kennung (Spielstände kennen sie). Ihre Beschreibung nimmt die Zahlen aus den Feldern
# (Platzhalter), die Gold-Kugel der Goldader steht als `GoldOrbLootConfig` in derselben Config.

const CORRUPTION_PATH: String = "res://src/config/runes/corruption/rune_corruption_config.tres"

var _corruption: RuneCorruptionConfig


func before_all() -> void:
	_corruption = load(CORRUPTION_PATH) as RuneCorruptionConfig


func _bonus(bonus_id: StringName) -> CorruptionBonusDef:
	return _corruption.get_bonus(bonus_id)


func test_every_common_bonus_has_its_class_and_keeps_its_id() -> void:
	var classes: Dictionary[StringName, String] = {
		&"unleashed": "UnleashedBonusDef",
		&"element_imprint": "ElementImprintBonusDef",
		&"afterburner": "AfterburnerBonusDef",
		&"coup_de_grace": "CoupDeGraceBonusDef",
		&"first_strike": "FirstStrikeBonusDef",
		&"big_game_hunter": "BigGameHunterBonusDef",
		&"shield_spark": "ShieldSparkBonusDef",
		&"blood_spring": "BloodSpringBonusDef",
		&"gold_vein": "GoldVeinBonusDef",
	}

	for bonus_id: StringName in classes:
		var bonus := _bonus(bonus_id)
		assert_not_null(bonus, bonus_id)
		assert_eq(bonus.get_script().get_global_name(), StringName(classes[bonus_id]), bonus_id)
		assert_false(bonus.is_double_edged, bonus_id)


func test_the_start_values_follow_the_prd() -> void:
	assert_true(_bonus(&"unleashed").removes_rune_price())
	assert_eq((_bonus(&"element_imprint") as ElementImprintBonusDef).damage_share_percent, 20.0)
	assert_eq((_bonus(&"afterburner") as AfterburnerBonusDef).duration_bonus_percent, 50.0)
	var grace := _bonus(&"coup_de_grace") as CoupDeGraceBonusDef
	assert_eq([grace.life_threshold_percent, grace.boss_damage_bonus_percent], [10.0, 30.0])
	assert_eq((_bonus(&"first_strike") as FirstStrikeBonusDef).damage_bonus_percent, 40.0)
	var hunter := _bonus(&"big_game_hunter") as BigGameHunterBonusDef
	assert_eq(
		[hunter.strong_damage_bonus_percent, hunter.normal_damage_price_percent], [25.0, 15.0]
	)
	var spark := _bonus(&"shield_spark") as ShieldSparkBonusDef
	assert_eq([spark.barrier_percent, float(spark.max_triggers_per_second)], [2.0, 5.0])
	var spring := _bonus(&"blood_spring") as BloodSpringBonusDef
	assert_eq([spring.heal_percent, float(spring.max_triggers_per_second)], [1.0, 5.0])
	assert_eq((_bonus(&"gold_vein") as GoldVeinBonusDef).drop_chance_percent, 5.0)


func test_the_descriptions_take_their_numbers_from_the_fields() -> void:
	var expected_parts: Dictionary[StringName, String] = {
		&"element_imprint": "20 %",
		&"afterburner": "50 %",
		&"coup_de_grace": "+30 %",
		&"first_strike": "+40 %",
		&"big_game_hunter": "−15 %",
		&"shield_spark": "2 %",
		&"blood_spring": "1 %",
		&"gold_vein": "5 %",
	}

	for bonus in _corruption.bonuses:
		assert_false(bonus.describe().contains("{"), "%s: Platzhalter übrig" % bonus.id)
		assert_eq(bonus.validate(), [] as Array[String], bonus.id)
	for bonus_id: StringName in expected_parts:
		assert_string_contains(_bonus(bonus_id).describe(), expected_parts[bonus_id])
	var first_strike := (_bonus(&"first_strike") as FirstStrikeBonusDef).duplicate()
	first_strike.damage_bonus_percent = 55.0
	assert_string_contains(first_strike.describe(), "+55 %")


func test_a_fresh_bonus_without_its_numbers_is_invalid() -> void:
	var fresh: Array[CorruptionBonusDef] = [
		ElementImprintBonusDef.new(),
		AfterburnerBonusDef.new(),
		CoupDeGraceBonusDef.new(),
		FirstStrikeBonusDef.new(),
		BigGameHunterBonusDef.new(),
		ShieldSparkBonusDef.new(),
		BloodSpringBonusDef.new(),
		GoldVeinBonusDef.new(),
	]

	for bonus in fresh:
		bonus.id = &"probe"
		bonus.display_name = "Probe"
		bonus.description = "ohne Zahl"
		var problems := " ".join(bonus.validate())
		assert_string_contains(problems, "Platzhalter", bonus.get_script().get_global_name())
	var grace := CoupDeGraceBonusDef.new()
	grace.life_threshold_percent = 100.0
	assert_string_contains(" ".join(grace.validate()), "life_threshold_percent")
	var spark := ShieldSparkBonusDef.new()
	spark.max_triggers_per_second = 0
	assert_string_contains(" ".join(spark.validate()), "max_triggers_per_second")


func test_the_gold_orb_grows_with_the_tier() -> void:
	var orb := _corruption.gold_orb

	assert_not_null(orb)
	assert_not_null(orb.texture)
	assert_eq(orb.validate(), [] as Array[String])
	assert_eq(orb.get_gold_per_orb(1), orb.gold_per_orb)
	assert_eq(orb.get_gold_per_orb(4), orb.gold_per_orb + 3 * orb.gold_per_orb_per_tier)
	assert_eq([orb.gold_per_orb, orb.gold_per_orb_per_tier], [3, 1])


func test_a_missing_gold_orb_is_reported() -> void:
	var copy := _corruption.duplicate() as RuneCorruptionConfig
	copy.gold_orb = null

	assert_string_contains(" ".join(copy.validate(null)), "gold_orb")
