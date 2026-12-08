extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 7, Etappe A3): Mechanik-Karten mit einer Rune derselben
# Mechanik wirken doppelt, wenn die Rune im Stab steckt – egal, in welcher Reihenfolge gewählt.


func _card(mechanic: CardMechanicEffect.Mechanic, amount: float) -> CardMechanicEffect:
	var effect := CardMechanicEffect.new()
	effect.mechanic = mechanic
	effect.amount = amount
	effect.affected_tags = AbilityTag.Tag.PROJECTILE
	return effect


func _ricochet() -> RicochetEffect:
	var rune := RicochetEffect.new()
	rune.bounces = 1
	return rune


func _tally(effects: Array[AbilityUpgradeEffect]) -> AbilityEffectTally:
	return AbilityEffectTally.from_effects(effects)


func test_a_bounce_card_alone_bounces_once() -> void:
	var tally := _tally(
		[_card(CardMechanicEffect.Mechanic.BOUNCE, 1.0)] as Array[AbilityUpgradeEffect]
	)

	assert_eq(tally.projectile_course.bounces, 1)
	assert_eq(tally.projectile_course.bounce_damage_loss_percent, 0.0, "die Karte kostet nichts")


func test_the_bounce_card_counts_double_with_the_rune_in_any_order() -> void:
	var card := _card(CardMechanicEffect.Mechanic.BOUNCE, 1.0)

	assert_eq(
		_tally([card, _ricochet()] as Array[AbilityUpgradeEffect]).projectile_course.bounces, 3
	)
	assert_eq(
		_tally([_ricochet(), card] as Array[AbilityUpgradeEffect]).projectile_course.bounces, 3
	)


func test_seeking_is_light_alone_and_strong_with_the_rune() -> void:
	var card := _card(CardMechanicEffect.Mechanic.SEEK, 45.0)
	var rune := SeekingEffect.new()
	rune.turn_deg_per_s = 60.0

	assert_eq(
		_tally([card] as Array[AbilityUpgradeEffect]).projectile_course.seek_turn_deg_per_s, 45.0
	)
	assert_eq(
		_tally([card, rune] as Array[AbilityUpgradeEffect]).projectile_course.seek_turn_deg_per_s,
		150.0
	)


func test_the_whirl_pull_doubles_with_the_vortex_rune() -> void:
	var card := _card(CardMechanicEffect.Mechanic.AREA_PULL, 30.0)
	var rune := PullEffect.new()
	rune.pull_px = 30.0

	assert_eq(_tally([card] as Array[AbilityUpgradeEffect]).area_shape.pull_px, 30.0)
	assert_eq(_tally([rune, card] as Array[AbilityUpgradeEffect]).area_shape.pull_px, 90.0)


func test_jump_range_and_feedback_go_into_the_chain() -> void:
	var tally := _tally(
		(
			[
				_card(CardMechanicEffect.Mechanic.JUMP_RANGE, 20.0),
				_card(CardMechanicEffect.Mechanic.JUMP_RANGE, 20.0),
				_card(CardMechanicEffect.Mechanic.FEEDBACK, 0.5),
			]
			as Array[AbilityUpgradeEffect]
		)
	)

	assert_eq(tally.chain_shape.jump_range_bonus_percent, 40.0)
	assert_eq(tally.chain_shape.feedback_heal_percent, 0.5)


func test_a_mechanic_card_only_reaches_its_tags() -> void:
	var card := _card(CardMechanicEffect.Mechanic.BOUNCE, 1.0)

	assert_true(card.applies_to_tags(AbilityTag.Tag.PROJECTILE | AbilityTag.Tag.FIRE))
	assert_false(card.applies_to_tags(AbilityTag.Tag.CHAIN | AbilityTag.Tag.LIGHTNING))
