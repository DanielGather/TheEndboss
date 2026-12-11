extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.5, Etappe B4): die Verschmelzungen der übrigen
# Start-Zauber. Je eine kommt nur mit ihrem Start-Zauber, Rang 10 und ihrer Zusatz-Fähigkeit auf
# Maximalstufe; ihre Würfe zählen als Träger (kein eigener Wurf) und tragen den Anteil der Karte.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const FUSIONS: Dictionary[String, Array] = {
	"pulse_shock_front": [DungeonAbility.Id.PULSE, "fire_wave"],
	"lance_thorn_cloak": [DungeonAbility.Id.FROST_LANCE, "flame_cloak"],
	"beam_sun_corona": [DungeonAbility.Id.EMBER_BEAM, "flame_cloak"],
	"spirits_fire_drakes": [DungeonAbility.Id.EMBER_SPIRITS, "unlock_meteor_shower"],
	"mine_wave": [DungeonAbility.Id.RUNE_MINE, "fire_wave"],
}

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig


func _state(start_spell: DungeonAbility.Id) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		start_spell,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.player_level = 30
	return state


func _roll(state: RunUpgradeState) -> Array[String]:
	return UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _ready_run(start_spell: DungeonAbility.Id, add_on_id: String) -> RunUpgradeState:
	var state := _state(start_spell)
	state.evolutions.extra_spell_rank = 10
	var add_on := _abilities.get_upgrade(add_on_id)
	while not state.is_maxed(add_on_id):
		state.apply(add_on)
	return state


func _fusion(option_id: String) -> SpellFusionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellFusionEffect


func _stats(option_id: String) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[_fusion(option_id)] as Array[AbilityUpgradeEffect]
	)


func test_each_fusion_comes_only_for_its_start_spell_with_its_add_on() -> void:
	for option_id in FUSIONS:
		var start_spell: DungeonAbility.Id = FUSIONS[option_id][0]
		var add_on_id: String = FUSIONS[option_id][1]
		var option := _abilities.get_upgrade(option_id)
		assert_true(option.is_spell_fusion(), option_id)

		var ready := _ready_run(start_spell, add_on_id)
		assert_true(_roll(ready).has(option_id), option_id)
		var early := _state(start_spell)
		early.evolutions.extra_spell_rank = 10
		assert_false(_roll(early).has(option_id), "ohne Zusatz: " + option_id)
		var other := DungeonAbility.Id.FIREBALL
		assert_false(
			_roll(_ready_run(other, add_on_id)).has(option_id), "anderer Start-Zauber: " + option_id
		)


func test_the_shock_front_sends_a_pulse_ahead_in_walking_direction() -> void:
	var stats := _stats("pulse_shock_front")
	var fusion := stats.spell_fusion

	var fronts := SpellFusionThrows.pulse_fronts(stats, Vector2(100.0, 100.0), Vector2(0.0, 2.0))

	assert_eq(fronts.size(), fusion.count)
	assert_eq(fronts[0].origin, Vector2(100.0, 100.0 + fusion.spacing_px))
	assert_almost_eq(fronts[0].damage_factor, fusion.get_damage_factor(), 0.001)
	var plain := _stats("lance_thorn_cloak")
	assert_eq(SpellFusionThrows.pulse_fronts(plain, Vector2.ZERO, Vector2.RIGHT).size(), 0)


func test_the_thorn_cloak_shoots_carrier_lances_at_the_coldest_enemy() -> void:
	var stats := _stats("lance_thorn_cloak")
	var near := TargetCandidate.create("near", Vector2(50.0, 0.0))
	var cold := TargetCandidate.create("cold", Vector2(0.0, 400.0))
	cold.cold = 0.8
	var pulse := AreaPulse.create(Vector2.ZERO, 100.0, [AbilityHit.create("near", 1.0)])

	var flights := SpellFusionThrows.coldest_lances(
		stats, Vector2.ZERO, [pulse] as Array[AreaPulse], [near, cold], _rng()
	)

	assert_eq(flights.size(), stats.projectiles.size())
	for flight in flights:
		assert_true(flight.is_carrier)
		assert_almost_eq(flight.velocity.angle(), PI / 2.0, 0.3, "auf den Kältesten")
		assert_almost_eq(flight.damage_roll.damage, stats.damage_per_hit * 0.6, 0.001)


func test_frozen_counts_as_coldest_and_ties_go_to_the_nearest() -> void:
	var far := TargetCandidate.create("far", Vector2(300.0, 0.0))
	var near := TargetCandidate.create("near", Vector2(30.0, 0.0))
	var frozen := TargetCandidate.create("frozen", Vector2(900.0, 0.0))

	assert_eq(SpellFusionThrows.find_coldest(Vector2.ZERO, [far, near]).id, "near")
	frozen.is_frozen = true
	assert_eq(SpellFusionThrows.find_coldest(Vector2.ZERO, [far, near, frozen]).id, "frozen")
	assert_null(SpellFusionThrows.find_coldest(Vector2.ZERO, [] as Array[TargetCandidate]))


func test_the_sun_corona_hits_everyone_the_cloak_hits_with_one_beam_tick() -> void:
	var stats := _stats("beam_sun_corona")
	var hits_of_tick: Array[AbilityHit] = [AbilityHit.create("a", 1.0), AbilityHit.create("b", 1.0)]
	var pulse := AreaPulse.create(Vector2.ZERO, 100.0, hits_of_tick)

	var ids := SpellFusionThrows.cloak_targets(stats, [pulse] as Array[AreaPulse])
	var hits := SpellFusionThrows.fusion_hits(
		stats, ids, AbilityHit.SOURCE_EMBER_BEAM, DamageMeterSource.PART_SIDE_BEAM, _rng()
	)

	assert_eq(ids, ["a", "b"] as Array[String])
	assert_eq(hits.size(), 2)
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)
	assert_eq(hits[0].element, stats.element)
	var base := stats.damage_per_hit * stats.spell_fusion.get_damage_factor()
	assert_true(
		(
			is_equal_approx(hits[0].amount, base)
			or is_equal_approx(hits[0].amount, base * stats.crit_damage)
		)
	)


func test_the_sun_corona_rays_end_once_at_every_hit_enemy_still_there() -> void:
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(10.0, 0.0)),
		TargetCandidate.create("b", Vector2(0.0, 20.0)),
	]
	var ids: Array[String] = ["b", "a", "b", "gone"]

	var ends := SpellFusionThrows.positions_of(ids, enemies)

	assert_eq(ends, PackedVector2Array([Vector2(0.0, 20.0), Vector2(10.0, 0.0)]))


func test_the_fire_drakes_strike_everyone_around_a_meteor_impact() -> void:
	var stats := _stats("spirits_fire_drakes")
	var inside := TargetCandidate.create("in", Vector2(520.0, 500.0))
	var outside := TargetCandidate.create("out", Vector2(900.0, 500.0))

	var ids := SpellFusionThrows.impact_targets(
		stats, [Vector2(500.0, 500.0)] as Array[Vector2], 80.0, [inside, outside]
	)

	assert_eq(ids, ["in"] as Array[String])
	var corona := _stats("beam_sun_corona")
	assert_eq(
		SpellFusionThrows.impact_targets(
			corona, [Vector2(500.0, 500.0)] as Array[Vector2], 80.0, [inside]
		),
		[] as Array[String],
		"nur mit Feuerdrachen"
	)


func test_the_mine_wave_lays_a_mine_every_spacing_as_far_as_the_wave_reaches() -> void:
	var stats := _stats("mine_wave")
	var fusion := stats.spell_fusion
	var pulse := AreaPulse.create(Vector2.ZERO, fusion.spacing_px * 2.5, [] as Array[AbilityHit])

	var mines := SpellFusionThrows.wave_mines(stats, [pulse] as Array[AreaPulse])

	assert_eq(mines.size(), fusion.count * 2, "zwei Abstände je Richtung")
	assert_eq(mines[0].origin, Vector2(fusion.spacing_px, 0.0))
	assert_eq(mines[1].origin, Vector2(fusion.spacing_px * 2.0, 0.0))
	var ring := _stats("fireball_ember_ring")
	assert_eq(SpellFusionThrows.wave_mines(ring, [pulse] as Array[AreaPulse]).size(), 0)
