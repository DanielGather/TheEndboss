extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4 und 15, Etappe B2): die Entwicklungen der
# Glutgeister. Geisterhorte rufen eigene Geister, die die nächsten Gegner am Hort stoßen
# (Geisterburg: zwei Horte, mehr Schaden); beim Ansturm stoßen alle Geister gemeinsam auf den
# nächsten Gegner (Geistersturm: jeder dritte doppelt); Seelenbindungen stoßen die Gegner mit dem
# meisten Leben doppelt so oft (Geisterketten: drei). Mit jeder Form der Geister.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const FRAME_MS: float = 16.0
const SPIRIT_EVOLUTIONS: Array[String] = ["spirits_hort", "spirits_charge", "spirits_bond"]

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _config: EmberSpiritsConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_config = _abilities.ember_spirits


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _stats(
	evolution_id: String, form: EmberSpiritsTalents.Form = EmberSpiritsTalents.Form.NONE
) -> EffectiveAbilityStats:
	var stats := AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect]
	)
	var talents := stats.spirit_talents
	talents.form = form
	# Was die Formknoten sonst setzen (Schwarm: voller Schaden, Koloss: Umkreis, Irrlichter: Flug).
	talents.swarm_damage_percent = 100.0
	talents.colossus_radius_px = 40.0
	talents.wisp_speed_px = 400.0
	talents.wisp_radius_px = 30.0
	return stats


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _enemy(enemy_id: String, at: Vector2, hp: float = 10.0) -> TargetCandidate:
	var enemy := TargetCandidate.create(enemy_id, at, 10.0)
	enemy.hp = hp
	return enemy


func _forms() -> Array[EmberSpiritsTalents.Form]:
	return (
		[
			EmberSpiritsTalents.Form.NONE,
			EmberSpiritsTalents.Form.SWARM,
			EmberSpiritsTalents.Form.COLOSSUS,
			EmberSpiritsTalents.Form.WISPS,
		]
		as Array[EmberSpiritsTalents.Form]
	)


func _run(
	carriers: SpiritCarriers,
	frames: int,
	at: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var rng := _rng()
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(carriers.advance(FRAME_MS, at, enemies, stats, _config, rng))
	return hits


func test_an_ember_spirits_run_gets_the_three_spirit_evolutions_and_their_completions() -> void:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.EMBER_SPIRITS,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)
	assert_eq(offer, SPIRIT_EVOLUTIONS)
	var completions: Dictionary[String, String] = {
		"spirits_hort": "spirits_castle",
		"spirits_charge": "spirits_storm",
		"spirits_bond": "spirits_chains",
	}
	for evolution_id in completions:
		var completion := _abilities.get_upgrade(completions[evolution_id])
		assert_eq(completion.completes_evolution_id, evolution_id)
		assert_eq(completion.scope, AbilityUpgradeOption.Scope.EMBER_SPIRITS)


func test_a_hort_calls_a_spirit_every_interval_up_to_its_maximum() -> void:
	var hort := _evolution("spirits_hort")
	var stats := _stats("spirits_hort")
	var carriers := SpiritCarriers.new()
	var none: Array[TargetCandidate] = []
	_run(carriers, 1, Vector2.ZERO, none, stats)
	assert_eq(carriers.get_horts().size(), 1)
	assert_eq(carriers.get_horts()[0].spirits, 0)

	_run(
		carriers,
		ceili(hort.interval_ms * (hort.max_spirits + 2) / FRAME_MS),
		Vector2.ZERO,
		none,
		stats
	)

	assert_eq(carriers.get_horts()[0].spirits, hort.max_spirits)
	assert_eq(carriers.get_markers().size(), 1)


func test_hort_spirits_attack_from_the_hort_with_every_form() -> void:
	for form in _forms():
		var stats := _stats("spirits_castle", form)
		var castle := stats.spell_evolution
		var carriers := SpiritCarriers.new()
		var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(50, 0), 1.0e6)]
		_run(carriers, ceili(castle.interval_ms / FRAME_MS) + 1, Vector2.ZERO, enemies, stats)
		var hort := carriers.get_horts()[0]
		assert_eq(hort.spell.get_spirit_count(stats), hort.spirits, "Form %d" % form)

		var hits := _run(
			carriers, ceili(stats.cooldown_ms * 3.0 / FRAME_MS), Vector2.ZERO, enemies, stats
		)

		assert_false(hits.is_empty(), "Form %d" % form)
		for hit in hits:
			assert_eq(hit.source_ability_id, AbilityHit.SOURCE_EMBER_SPIRITS)


func test_hort_spirits_strike_with_the_share_of_the_castle() -> void:
	var stats := _stats("spirits_castle")
	var castle := stats.spell_evolution
	var carriers := SpiritCarriers.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(50, 0), 1.0e6)]
	_run(carriers, ceili(castle.interval_ms / FRAME_MS) + 1, Vector2.ZERO, enemies, stats)

	var hits := _run(
		carriers, ceili(stats.cooldown_ms * 3.0 / FRAME_MS), Vector2.ZERO, enemies, stats
	)

	assert_false(hits.is_empty())
	var plain := stats.damage_per_hit * castle.get_damage_factor()
	assert_almost_eq(hits[0].amount, plain, plain * 0.01, "100 % Gestalt mal 130 %")


func test_a_new_hort_rises_where_the_figure_walks_on_and_the_oldest_gives_way() -> void:
	var castle := _evolution("spirits_castle")
	var stats := _stats("spirits_castle")
	var carriers := SpiritCarriers.new()
	var none: Array[TargetCandidate] = []
	for step in 4:
		_run(carriers, 1, Vector2(step * (castle.radius_px + 1.0), 0), none, stats)

	assert_eq(carriers.get_horts().size(), castle.count)
	assert_almost_eq(carriers.get_horts()[1].position.x, 3.0 * (castle.radius_px + 1.0), 0.001)


func test_the_charge_sends_every_spirit_at_the_nearest_enemy() -> void:
	for form: EmberSpiritsTalents.Form in [
		EmberSpiritsTalents.Form.NONE, EmberSpiritsTalents.Form.COLOSSUS
	]:
		var spell := EmberSpiritsStartSpell.create(_config, 0)
		var stats := _stats("spirits_charge", form)
		var enemies: Array[TargetCandidate] = [
			_enemy("near", Vector2(60, 0)), _enemy("far", Vector2(0, 150))
		]
		var hits: Array[AbilityHit] = []
		for _frame in 100:
			hits.append_array(spell.lead(FRAME_MS, Vector2.ZERO, enemies, stats, _rng()))
			if not hits.is_empty():
				break

		assert_false(hits.is_empty(), "Form %d" % form)
		for hit in hits:
			assert_eq(hit.target_id, "near", "Form %d" % form)


func test_the_spirit_storm_hits_double_every_third_charge() -> void:
	var spell := EmberSpiritsStartSpell.create(_config, 0)
	var stats := _stats("spirits_storm")
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(60, 0))]
	var amounts: Array[float] = []
	for _frame in ceili(stats.cooldown_ms * 4.0 / FRAME_MS):
		var hits := spell.lead(FRAME_MS, Vector2.ZERO, enemies, stats, _rng())
		if not hits.is_empty():
			amounts.append(hits[0].amount)

	assert_gte(amounts.size(), 3)
	assert_almost_eq(amounts[2], amounts[0] * 2.0, 0.001)
	assert_almost_eq(amounts[1], amounts[0], 0.001)


func test_soul_bonds_hold_the_toughest_enemies_and_strike_twice_as_often() -> void:
	for evolution_id: String in ["spirits_bond", "spirits_chains"]:
		var stats := _stats(evolution_id)
		var bond := stats.spell_evolution
		var carriers := SpiritCarriers.new()
		var enemies: Array[TargetCandidate] = [
			_enemy("weak", Vector2(50, 0), 5.0),
			_enemy("tough", Vector2(80, 0), 500.0),
			_enemy("mid", Vector2(90, 0), 50.0),
			_enemy("strong", Vector2(70, 0), 100.0),
		]

		var hits := _run(
			carriers, ceili(stats.cooldown_ms * 4.0 / FRAME_MS), Vector2.ZERO, enemies, stats
		)

		var expected_ids: Array[String] = ["tough", "strong", "mid"]
		assert_eq(carriers.get_bond_ids(), expected_ids.slice(0, bond.count), evolution_id)
		var on_tough := hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "tough")
		assert_between(on_tough.size(), 7, 9, evolution_id + ": zwei Stöße je Takt, 4 Takte")


func test_a_bond_jumps_when_its_enemy_is_gone() -> void:
	var stats := _stats("spirits_bond")
	var carriers := SpiritCarriers.new()
	var enemies: Array[TargetCandidate] = [
		_enemy("tough", Vector2(80, 0), 500.0), _enemy("next", Vector2(60, 0), 20.0)
	]
	_run(carriers, 1, Vector2.ZERO, enemies, stats)
	var survivors: Array[TargetCandidate] = [enemies[1]]

	_run(carriers, 1, Vector2.ZERO, survivors, stats)

	assert_eq(carriers.get_bond_ids(), ["next"] as Array[String])
