extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum, Etappe 9): Die Schadens-Preise mehrerer Runen multiplizieren sich
# (jede nimmt ihren Anteil vom Rest), statt sich zu addieren. Zusammengezählt lagen drei Runen über
# 100 %, und im Boss-Kampf blieb kein Schaden übrig. Die Stärke rechnet ohnehin mit dem Produkt der
# gemessenen Faktoren je Rune.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _after_price(rune: SupportRuneDef, level: int) -> float:
	return 1.0 - rune.get_damage_cost_percent(level) / 100.0


func _loadout(rune_ids: Array[StringName], level: int) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in rune_ids.size():
		supports[slot_index] = SocketedRune.create(rune_ids[slot_index], level)
	var rune_set := StaffRuneSet.create(&"fireball", supports)
	var outcome := StaffLoadout.build(staff, ItemQuality.Tier.NORMAL, rune_set, _content)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func test_a_price_effect_multiplies_what_is_left_of_the_damage() -> void:
	var tally := AbilityEffectTally.new()
	var bonus := DamageBonusEffect.new()
	bonus.percent = 50.0

	bonus.accumulate_into(tally)
	DamagePriceEffect.create(20.0).accumulate_into(tally)
	DamagePriceEffect.create(50.0).accumulate_into(tally)

	# (1 + 0,5) × 0,8 × 0,5 = 0,6.
	assert_almost_eq(tally.get_damage_factor(), 0.6, 0.000001)


func test_every_three_runes_leave_the_product_of_their_prices_in_the_boss_fight() -> void:
	# Jede Dreier-Kombination auf jeder Stufe: Im Boss-Kampf bleibt das Produkt der drei Preise mal
	# die Zuschläge der Runen, und das liegt über dem Mindestanteil der Upgrades.
	var limits := _content.dungeon.dungeon_config.upgrade_limits
	var runes := _content.runes.support_runes
	for level in range(1, _content.runes.config.max_level + 1):
		for first in runes.size():
			for second in range(first + 1, runes.size()):
				for third in range(second + 1, runes.size()):
					var trio: Array[SupportRuneDef] = [runes[first], runes[second], runes[third]]
					var remaining := 1.0
					var ids: Array[StringName] = []
					for rune in trio:
						remaining *= _after_price(rune, level)
						ids.append(rune.id)
					var loadout := _loadout(ids, level)
					var boost := BossFireballBoost.from_effects(loadout.effects, limits)
					var label := "%s Stufe %d" % [ids, level]
					assert_gt(remaining, limits.min_damage_factor, label)
					assert_gte(boost.damage_factor, remaining - 0.000001, label)


func test_no_reference_figure_loses_its_damage_to_the_prices() -> void:
	var limits := _content.dungeon.dungeon_config.upgrade_limits
	for figure in _content.balancing.reference_characters:
		var loadout := ReferenceCharacterCalc.get_staff_loadout(figure, _content)
		if loadout == null:
			continue
		var boost := BossFireballBoost.from_effects(loadout.effects, limits)
		assert_gt(boost.damage_factor, 0.25, figure.display_name)


func test_the_simulated_boss_fight_keeps_the_limits_of_the_upgrades() -> void:
	# Wie die Arena (`FireballWeapon`): Der Schaden fällt auch in der Simulation nie unter den
	# Mindestanteil.
	var fighter := SimulatedFighter.from_figure(
		_content.balancing.get_reference_character("Endgear"), _content
	)
	var penalties: Array[AbilityUpgradeEffect] = []
	for penalty_index in 3:
		var penalty := DamageBonusEffect.new()
		penalty.percent = -45.0
		penalties.append(penalty)
	fighter.rune_effects = penalties

	var limits := _content.dungeon.dungeon_config.upgrade_limits
	var boost := BossFireballBoost.from_effects(fighter.get_boss_effects(), fighter.upgrade_limits)

	assert_eq(fighter.upgrade_limits, limits)
	assert_almost_eq(boost.damage_factor, limits.min_damage_factor, 0.000001)
