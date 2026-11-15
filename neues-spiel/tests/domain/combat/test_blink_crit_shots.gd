extends GutTest

# Neu (Schlüsselknoten "Blinkfeuer", Wunsch von Daniel vom 15.11.2026): Nach einem Blink sind die
# nächsten Schüsse kritisch. Ein neuer Blink füllt auf, addiert aber nicht.


func test_without_a_blink_no_shot_is_critical() -> void:
	var crit_shots := BlinkCritShots.create(2)

	assert_false(crit_shots.take_shot())


func test_a_blink_makes_the_next_shots_critical() -> void:
	var crit_shots := BlinkCritShots.create(2)

	crit_shots.on_blink()

	assert_true(crit_shots.take_shot())
	assert_true(crit_shots.take_shot())
	assert_false(crit_shots.take_shot())


func test_a_second_blink_refills_but_does_not_add_up() -> void:
	var crit_shots := BlinkCritShots.create(2)
	crit_shots.on_blink()
	crit_shots.take_shot()

	crit_shots.on_blink()
	crit_shots.on_blink()

	assert_eq(crit_shots.get_remaining(), 2)


func test_without_the_keystone_a_blink_changes_nothing() -> void:
	var crit_shots := BlinkCritShots.create(0)

	crit_shots.on_blink()

	assert_false(crit_shots.take_shot())


func test_the_effect_adds_its_shots_to_the_tally() -> void:
	var effect := CritShotsAfterBlinkEffect.new()
	effect.shots = 2

	var tally := AbilityEffectTally.from_effects([effect, effect] as Array[AbilityUpgradeEffect])

	assert_eq(tally.crit_shots_after_blink, 4)
	assert_eq(effect.validate(), [] as Array[String])
	effect.shots = 0
	assert_eq(effect.validate().size(), 1)
