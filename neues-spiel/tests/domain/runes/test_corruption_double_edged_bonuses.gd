extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 8): die sechs zweischneidigen Zusatzboni als
# Unterklassen von `CorruptionBonusDef` mit eigenen Zahlen, Texten aus den Feldern und
# `validate()`. Die Kennungen in der .tres bleiben (sonst lehnt das Laden Stücke ab).

const TOLERANCE: float = 0.0001

var _corruption: RuneCorruptionConfig


func before_all() -> void:
	_corruption = SaveFixture.load_content().runes.corruption


func test_each_double_edged_bonus_has_its_class_and_id() -> void:
	assert_true(_corruption.get_bonus(&"bloodletting") is BloodlettingBonusDef)
	assert_true(_corruption.get_bonus(&"unstable") is UnstableBonusDef)
	assert_true(_corruption.get_bonus(&"glass_core") is GlassCoreBonusDef)
	assert_true(_corruption.get_bonus(&"loner") is LonerBonusDef)
	assert_true(_corruption.get_bonus(&"guide_rune") is GuideRuneBonusDef)
	assert_true(_corruption.get_bonus(&"voracious") is VoraciousBonusDef)
	for bonus_id: StringName in [
		&"bloodletting", &"unstable", &"glass_core", &"loner", &"guide_rune", &"voracious"
	]:
		assert_true(_corruption.get_bonus(bonus_id).is_double_edged, String(bonus_id))
	assert_eq(_corruption.validate(SaveFixture.load_content().runes), [] as Array[String])


func test_start_values_of_the_prd() -> void:
	var bloodletting := _corruption.get_bonus(&"bloodletting") as BloodlettingBonusDef
	assert_eq(bloodletting.level_bonus, 1)
	assert_almost_eq(bloodletting.life_cost_percent, 1.0, TOLERANCE)
	var unstable := _corruption.get_bonus(&"unstable") as UnstableBonusDef
	assert_almost_eq(unstable.double_chance_percent, 15.0, TOLERANCE)
	assert_almost_eq(unstable.fizzle_chance_percent, 10.0, TOLERANCE)
	var glass := _corruption.get_bonus(&"glass_core") as GlassCoreBonusDef
	assert_eq(glass.copies, 2)
	assert_almost_eq(glass.damage_taken_percent, 15.0, TOLERANCE)
	var loner := _corruption.get_bonus(&"loner") as LonerBonusDef
	assert_eq(loner.alone_level_bonus, 2)
	assert_eq(loner.crowded_level_malus, 1)
	assert_eq((_corruption.get_bonus(&"guide_rune") as GuideRuneBonusDef).neighbor_level_bonus, 1)
	var voracious := _corruption.get_bonus(&"voracious") as VoraciousBonusDef
	assert_eq(voracious.copies, 2)
	assert_eq(voracious.slot_span, 2)


func test_the_hooks_of_the_bonuses() -> void:
	var guide := _corruption.get_bonus(&"guide_rune")
	assert_false(guide.acts_itself())
	assert_eq(guide.get_neighbor_level_bonus(), 1)
	var loner := _corruption.get_bonus(&"loner")
	assert_eq(loner.get_own_level_bonus(true), 2)
	assert_eq(loner.get_own_level_bonus(false), -1)
	assert_eq(_corruption.get_bonus(&"bloodletting").get_own_level_bonus(false), 1)
	assert_eq(_corruption.get_bonus(&"voracious").get_slot_span(), 2)
	assert_eq(_corruption.get_bonus(&"voracious").get_copies(), 2)
	assert_eq(_corruption.get_bonus(&"glass_core").get_copies(), 2)
	assert_eq(_corruption.get_bonus(&"glass_core").get_slot_span(), 1)
	var common := _corruption.get_bonus(&"first_strike")
	assert_true(common.acts_itself())
	assert_eq(common.get_own_level_bonus(true), 0)
	assert_eq(common.get_neighbor_level_bonus(), 0)
	assert_eq(common.get_copies(), 1)
	assert_eq(common.get_slot_span(), 1)


func test_the_bonuses_write_their_numbers_into_the_shape() -> void:
	var shape := CorruptionShape.new()
	_corruption.get_bonus(&"bloodletting").add_to(shape, Element.Kind.NONE)
	_corruption.get_bonus(&"unstable").add_to(shape, Element.Kind.NONE)
	_corruption.get_bonus(&"glass_core").add_to(shape, Element.Kind.NONE)

	var unstable := _corruption.get_bonus(&"unstable") as UnstableBonusDef
	assert_almost_eq(shape.cast_life_cost_share, 0.01, TOLERANCE)
	assert_almost_eq(shape.double_cast_chance, unstable.double_chance_percent / 100.0, TOLERANCE)
	assert_almost_eq(shape.fizzle_chance, unstable.fizzle_chance_percent / 100.0, TOLERANCE)
	assert_almost_eq(shape.double_cast_angle_deg, unstable.double_angle_deg, TOLERANCE)
	assert_almost_eq(shape.damage_taken_factor, 1.15, TOLERANCE)
	assert_true(shape.has_any())


func test_the_texts_come_from_the_fields() -> void:
	var bloodletting := _corruption.get_bonus(&"bloodletting") as BloodlettingBonusDef
	var text := bloodletting.describe()
	assert_false(text.contains("{"), text)
	var changed := bloodletting.duplicate() as BloodlettingBonusDef
	changed.life_cost_percent = 3.0
	assert_true(changed.describe().contains("3 %"), changed.describe())
	for bonus_id: StringName in [&"unstable", &"glass_core", &"loner", &"guide_rune", &"voracious"]:
		var described := _corruption.get_bonus(bonus_id).describe()
		assert_false(described.contains("{"), described)
	assert_true(_corruption.get_bonus(&"unstable").describe().contains("15 %"))
	assert_true(_corruption.get_bonus(&"glass_core").describe().contains("15 %"))


func test_invalid_values_are_reported() -> void:
	var unstable := _corruption.get_bonus(&"unstable").duplicate() as UnstableBonusDef
	unstable.double_chance_percent = 70.0
	unstable.fizzle_chance_percent = 40.0
	assert_false(unstable.validate().is_empty(), "zusammen über 100 %")
	var glass := _corruption.get_bonus(&"glass_core").duplicate() as GlassCoreBonusDef
	glass.copies = 1
	assert_false(glass.validate().is_empty())
	var loner := _corruption.get_bonus(&"loner").duplicate() as LonerBonusDef
	loner.crowded_level_malus = -1
	assert_false(loner.validate().is_empty())
	var guide := _corruption.get_bonus(&"guide_rune").duplicate() as GuideRuneBonusDef
	guide.neighbor_level_bonus = 0
	assert_false(guide.validate().is_empty())
	var voracious := _corruption.get_bonus(&"voracious").duplicate() as VoraciousBonusDef
	voracious.slot_span = 1
	assert_false(voracious.validate().is_empty())
	var bloodletting := _corruption.get_bonus(&"bloodletting").duplicate() as BloodlettingBonusDef
	bloodletting.life_cost_percent = 0.0
	assert_false(bloodletting.validate().is_empty())
