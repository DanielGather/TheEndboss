extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 5.4, Etappe 11): Obergrenzen je Sekunde von Widerhall (2)
# und Todesfunke (4), Zähler der Überladung (jeder 10. Wurf), die Treffer von Widerhall und Nova.


func _shape() -> SupportTriggerShape:
	var shape := SupportTriggerShape.new()
	shape.reverb_percent = 40.0
	shape.reverb_per_second = 2
	shape.spark_percent = 50.0
	shape.spark_radius_px = 80.0
	shape.spark_per_second = 4
	shape.overcharge_every = 10
	shape.overcharge_damage_percent = 250.0
	shape.overcharge_size_factor = 2.0
	return shape


func test_reverb_and_spark_follow_their_limit_in_a_sliding_second() -> void:
	var state := SupportTriggerState.new()
	var shape := _shape()
	var reverbs := 0
	var sparks := 0
	for _event in 10:
		reverbs += 1 if state.take_reverb(shape, 0.0) else 0
		sparks += 1 if state.take_spark(shape, 0.0) else 0
	assert_eq(reverbs, 2)
	assert_eq(sparks, 4)
	assert_false(state.take_reverb(shape, 999.0))
	assert_true(state.take_reverb(shape, 1000.0))


func test_without_a_rune_nothing_happens() -> void:
	var state := SupportTriggerState.new()
	var shape := SupportTriggerShape.new()

	assert_false(state.take_reverb(shape, 0.0))
	assert_false(state.take_spark(shape, 0.0))
	assert_false(state.is_next_overcharged(shape))


func test_the_tenth_cast_is_overcharged() -> void:
	var state := SupportTriggerState.new()
	var shape := _shape()
	var overcharged: Array[int] = []
	for cast in range(1, 31):
		if state.is_next_overcharged(shape):
			overcharged.append(cast)
		state.count_cast()

	assert_eq(overcharged, [10, 20, 30] as Array[int])


func test_a_reverb_hits_the_same_target_with_its_share_and_triggers_nothing() -> void:
	var hit := AbilityHit.create("7", 100.0, true)
	hit.element = Element.Kind.FROST
	hit.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	hit.lifesteal_coefficient = 0.5

	var reverb := SupportTriggerHits.reverb_of(hit, 40.0)

	assert_eq(reverb.target_id, "7")
	assert_almost_eq(reverb.amount, 40.0, 0.0001)
	assert_false(reverb.is_crit)
	assert_eq(reverb.element, Element.Kind.FROST)
	assert_eq(reverb.source_ability_id, AbilityHit.SOURCE_REVERB)
	assert_eq(reverb.lifesteal_coefficient, 0.5)
