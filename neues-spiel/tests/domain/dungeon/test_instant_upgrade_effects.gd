extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 6 und 4.5): Was eine gewählte Karte sofort bewirkt. Glutherz heilt
# 25 % des fehlenden Lebens (über `heal`) und erhöht nie das maximale Leben; die Ersatzkarten heilen
# oder geben EXP. Die Sofortheilung wird später von Geisterbrand gemindert, die Belohnung nicht.

const TOLERANCE: float = 0.0001

var _vitals: PlayerVitals
var _leveling: RunLeveling


func before_each() -> void:
	_vitals = PlayerVitals.create(100.0)
	_leveling = RunLeveling.create(DungeonConfigFixture.build_config())


func _ember_heart() -> RegenBonusEffect:
	var effect := RegenBonusEffect.new()
	effect.amount_per_s = 0.2
	effect.instant_heal_missing_fraction = 0.25
	return effect


func test_ember_heart_heals_a_quarter_of_the_missing_life_and_never_raises_the_maximum() -> void:
	_vitals.hp = 20.0

	var result := InstantUpgradeEffects.apply(_ember_heart(), _vitals, _leveling)

	assert_almost_eq(result.healed, 20.0, TOLERANCE, "25 % von 80 fehlenden")
	assert_almost_eq(_vitals.hp, 40.0, TOLERANCE)
	assert_eq(_vitals.max_hp, 100.0)


func test_ember_heart_heals_nothing_at_full_life() -> void:
	var result := InstantUpgradeEffects.apply(_ember_heart(), _vitals, _leveling)

	assert_eq(result.healed, 0.0)
	assert_eq(_vitals.hp, 100.0)


func test_ember_heart_without_an_instant_part_only_adds_regeneration() -> void:
	var effect := RegenBonusEffect.new()
	effect.amount_per_s = 0.2
	_vitals.hp = 20.0

	var result := InstantUpgradeEffects.apply(effect, _vitals, _leveling)

	assert_eq(result.healed, 0.0)
	assert_eq(_vitals.hp, 20.0)


func test_the_heal_filler_heals_half_of_the_missing_life_as_a_reward() -> void:
	var filler := InstantHealEffect.new()
	_vitals.hp = 40.0

	var result := InstantUpgradeEffects.apply(filler, _vitals, _leveling)

	assert_almost_eq(result.healed, 30.0, TOLERANCE)
	assert_eq(filler.get_heal_source(), PlayerVitals.SOURCE_REWARD)
	assert_eq(_ember_heart().get_heal_source(), PlayerVitals.SOURCE_UPGRADE)


func test_the_exp_filler_gives_exp_and_reports_new_level_ups() -> void:
	var filler := InstantXpEffect.new()
	filler.amount = _leveling.get_xp_threshold()

	var result := InstantUpgradeEffects.apply(filler, _vitals, _leveling)

	assert_eq(result.level_ups, 1)
	assert_eq(_leveling.get_level(), 2)


func test_an_effect_without_an_instant_part_changes_nothing() -> void:
	_vitals.hp = 50.0

	var result := InstantUpgradeEffects.apply(DamageBonusEffect.new(), _vitals, _leveling)

	assert_eq(result.healed, 0.0)
	assert_eq(result.level_ups, 0)
	assert_eq(_vitals.hp, 50.0)


func test_the_fillers_are_valid_and_describe_themselves() -> void:
	var texts := UpgradeStrengthTexts.new()

	assert_eq(InstantHealEffect.new().validate(), [] as Array[String])
	assert_eq(InstantXpEffect.new().validate(), [] as Array[String])
	assert_eq(InstantHealEffect.new().describe_strength(texts), "Heilt 50 % des fehlenden Lebens")
	assert_eq(InstantXpEffect.new().describe_strength(texts), "+50 EXP")
	var invalid := InstantXpEffect.new()
	invalid.amount = 0
	assert_string_contains(" ".join(invalid.validate()), "amount")
