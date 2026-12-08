extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.2 und 9.4, Etappe A4): Was Zauberkarten und die
# Rhythmus-Entwicklungen an den Werten ändern: Salvenfeuer und Trommelfeuer (Salve, Takt aus der
# Abklingzeit, Anstieg je Wurf), Dauerentladung, Hitzekern, Zweig; die Vollendung ersetzt ihre
# Entwicklung. Die Werte kommen aus der echten Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _effect(option_id: String) -> AbilityUpgradeEffect:
	return _abilities.get_upgrade(option_id).effect


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _effect(option_id) as SpellEvolutionEffect


func _compute(
	effects: Array[AbilityUpgradeEffect], talents: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		effects,
		null,
		talents
	)


func test_salvo_throws_its_count_spread_over_its_time_and_more_often() -> void:
	var plain := _compute([])
	var salvo := _evolution("fireball_salvo")

	var stats := _compute([salvo] as Array[AbilityUpgradeEffect])

	assert_eq(stats.volley_shots, salvo.count)
	assert_almost_eq(stats.volley_interval_ms, salvo.spread_ms / (salvo.count - 1), 0.001)
	assert_almost_eq(stats.cooldown_ms, plain.cooldown_ms / salvo.rate_factor, 0.001)
	assert_eq(stats.spell_evolution, salvo)


func test_the_salvo_keeps_cooldown_cards_useful() -> void:
	var salvo := _evolution("fireball_salvo")
	var swift := _effect("fireball_swift_fire")

	var slow := _compute([salvo] as Array[AbilityUpgradeEffect])
	var fast := _compute([salvo, swift] as Array[AbilityUpgradeEffect])

	assert_lt(fast.cooldown_ms, slow.cooldown_ms)


func test_drum_fire_grows_with_every_shot_of_the_salvo() -> void:
	var drum := _evolution("fireball_drum_fire")
	var stats := _compute([drum] as Array[AbilityUpgradeEffect])
	var pattern := CastPattern.new()
	var amounts: Array[float] = []

	for shot in drum.count:
		pattern.next_cooldown_ms(stats.cooldown_ms, stats.volley_shots, stats.volley_interval_ms)
		amounts.append(DungeonSpellCarriers.with_ramp(stats, pattern).damage_per_hit)

	assert_almost_eq(amounts[0], stats.damage_per_hit, 0.001)
	var growth := 1.0 + drum.ramp_percent / 100.0
	for index in range(1, amounts.size()):
		assert_almost_eq(amounts[index], amounts[index - 1] * growth, 0.001)


func test_the_completion_replaces_its_evolution_in_any_order() -> void:
	var salvo := _evolution("fireball_salvo")
	var drum := _evolution("fireball_drum_fire")

	var tally := AbilityEffectTally.from_effects([salvo, drum] as Array[AbilityUpgradeEffect])
	var reversed := AbilityEffectTally.from_effects([drum, salvo] as Array[AbilityUpgradeEffect])

	assert_eq(tally.spell_evolution, drum)
	assert_eq(reversed.spell_evolution, drum)


func test_steady_discharge_comes_more_often_with_less_damage() -> void:
	var discharge := _evolution("chain_steady_discharge")
	var plain := _compute([])

	var stats := _compute([discharge] as Array[AbilityUpgradeEffect])

	assert_almost_eq(stats.cooldown_ms, plain.cooldown_ms / discharge.rate_factor, 0.001)
	assert_almost_eq(
		stats.damage_per_hit, plain.damage_per_hit * discharge.get_damage_factor(), 0.001
	)


func test_heat_core_grows_explosion_ball_and_puddles() -> void:
	var core := _effect("fireball_heat_core") as FireballAreaEffect
	var explosion := AbilityStatsFixture.build_explosion()
	var factor := 1.0 + core.percent / 100.0
	var talents: Array[AbilityUpgradeEffect] = [SunfireEffect.new(), _ember_seed()]
	var plain := _compute([explosion] as Array[AbilityUpgradeEffect], talents)

	var stats := _compute([explosion, core] as Array[AbilityUpgradeEffect], talents)

	assert_almost_eq(stats.explosion_radius_px, plain.explosion_radius_px * factor, 0.001)
	assert_almost_eq(stats.talents.size_multiplier, plain.talents.size_multiplier * factor, 0.001)
	var plain_puddle := 1.0 + plain.talents.puddle_radius_bonus_percent / 100.0
	assert_almost_eq(
		1.0 + stats.talents.puddle_radius_bonus_percent / 100.0, plain_puddle * factor, 0.001
	)


func test_branch_adds_start_targets() -> void:
	var branch := _effect("chain_branch")

	var tally := AbilityEffectTally.from_effects([branch, branch] as Array[AbilityUpgradeEffect])

	assert_eq(tally.chain_shape.extra_start_targets, 2)


func _ember_seed() -> EmberSeedEffect:
	var seed_effect := EmberSeedEffect.new()
	seed_effect.puddle = FirePuddleParams.new()
	seed_effect.puddle.duration_ms = 2000.0
	seed_effect.puddle.radius_px = 50.0
	seed_effect.puddle.damage_percent = 20.0
	seed_effect.puddle.tick_ms = 500.0
	seed_effect.puddle.max_puddles = 2
	return seed_effect
