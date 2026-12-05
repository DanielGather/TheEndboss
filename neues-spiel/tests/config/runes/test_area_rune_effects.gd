extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 8): die Effekte der Flächen-Runen prüfen sich selbst
# (Regel 8), und `AreaBonusEffect` kennt seit dieser Etappe Abzüge (den Radius-Preis von
# Sammellinse und Pulsieren) wie `DamageBonusEffect`.


func _ground(duration_ms: float) -> FirePuddleParams:
	var ground := FirePuddleParams.new()
	ground.duration_ms = duration_ms
	return ground


func test_an_area_bonus_may_be_a_price_but_not_zero_or_beyond_its_limits() -> void:
	var effect := AreaBonusEffect.new()
	for valid: float in [-25.0, -90.0, 30.0, 100.0, 105.0, 200.0]:
		effect.percent = valid
		assert_eq(effect.validate(), [] as Array[String], str(valid))
	for invalid: float in [0.0, -91.0, 201.0, INF]:
		effect.percent = invalid
		assert_false(effect.validate().is_empty(), str(invalid))
	effect.percent = -20.0
	assert_true(effect.is_price())
	effect.percent = 20.0
	assert_false(effect.is_price())


func test_an_area_price_shrinks_the_area_and_the_limit_keeps_a_rest() -> void:
	var price := AreaBonusEffect.new()
	price.percent = -50.0
	var limits := UpgradeLimits.new()
	limits.min_area_factor = 0.4
	var effects: Array[AbilityUpgradeEffect] = [price]
	assert_almost_eq(AbilityEffectTally.from_effects(effects).area_bonus_percent, -50.0, 0.001)
	effects.append(price)
	var limited := AbilityEffectTally.from_effects(effects, limits)
	assert_almost_eq(limited.area_bonus_percent, -60.0, 0.001, "höchstens −60 % bei 0,4")
	assert_eq(limits.validate(), [] as Array[String])
	limits.min_area_factor = 0.0
	assert_false(limits.validate().is_empty())


func test_lingering_needs_its_ground_and_the_longest_ground_wins() -> void:
	var effect := LingeringAreaEffect.new()
	assert_false(effect.validate().is_empty(), "ohne Boden")
	effect.ground = _ground(2000.0)
	assert_eq(effect.validate(), [] as Array[String])
	effect.ground.tick_ms = 0.0
	assert_false(effect.validate().is_empty(), "die Werte des Bodens prüfen sich mit")
	assert_eq(effect.get_needed_tags(), AbilityTag.Tag.AREA)

	var short := LingeringAreaEffect.new()
	short.ground = _ground(2000.0)
	var long := LingeringAreaEffect.new()
	long.ground = _ground(4000.0)
	var effects: Array[AbilityUpgradeEffect] = [long, short]
	assert_eq(AbilityEffectTally.from_effects(effects).area_shape.ground, long.ground)


func test_pull_is_positive_and_two_pulls_add_up() -> void:
	var effect := PullEffect.new()
	effect.pull_px = 0.0
	assert_false(effect.validate().is_empty())
	effect.pull_px = 30.0
	assert_eq(effect.validate(), [] as Array[String])
	assert_eq(effect.get_needed_tags(), AbilityTag.Tag.AREA)
	var effects: Array[AbilityUpgradeEffect] = [effect, effect]
	assert_almost_eq(AbilityEffectTally.from_effects(effects).area_shape.pull_px, 60.0, 0.001)


func test_the_pull_never_goes_past_the_middle() -> void:
	var shape := AreaShape.new()
	shape.pull_px = 45.0
	assert_almost_eq(shape.get_pull_distance(100.0), 45.0, 0.001)
	assert_almost_eq(shape.get_pull_distance(20.0), 20.0, 0.001)
	assert_almost_eq(shape.get_pull_distance(0.0), 0.0, 0.001)
