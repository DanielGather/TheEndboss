extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4 und 15, Etappe B2): die Entwicklungen des
# Glutstrahls. Gluttürme brennen eigene Strahlen (Turmkette: Linien zwischen ihnen), Hitzestöße
# schalten den Strahl an und aus (jeder Stoß mit voller Hitze; Dauerglut: die Hitze bleibt),
# Glutsäulen brechen unter dem Ziel aus dem Boden (Säulenfeld: drei, die wandern). Mit jeder Form.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const FRAME_MS: float = 16.0
const BEAM_EVOLUTIONS: Array[String] = ["beam_glow_tower", "beam_heat_bursts", "beam_glow_pillar"]

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _config: EmberBeamConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_config = _abilities.ember_beam


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _stats(evolution_id: String, form: EmberBeamTalents.Form) -> EffectiveAbilityStats:
	var stats := AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect]
	)
	stats.beam_talents.form = form
	if form == EmberBeamTalents.Form.BEACON:
		# Was der Talentknoten Leuchtfeuer sonst setzt: ein Strahl, eine Runde je Sekunde.
		stats.beam_talents.beacon_beams = 1
		stats.beam_talents.beacon_round_ms = 1000.0
		stats.beam_talents.beacon_tick_count = 1
	return stats


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _forms() -> Array[EmberBeamTalents.Form]:
	return (
		[
			EmberBeamTalents.Form.NONE,
			EmberBeamTalents.Form.PRISM,
			EmberBeamTalents.Form.WELDING_TORCH,
			EmberBeamTalents.Form.BEACON,
		]
		as Array[EmberBeamTalents.Form]
	)


func _run(
	carriers: BeamCarriers,
	frames: int,
	at: Vector2,
	main_target: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var rng := _rng()
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(carriers.advance(FRAME_MS, at, main_target, enemies, stats, _config, rng))
	return hits


func test_an_ember_beam_run_gets_the_three_beam_evolutions_and_their_completions() -> void:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.EMBER_BEAM,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)
	assert_eq(offer, BEAM_EVOLUTIONS)
	var completions: Dictionary[String, String] = {
		"beam_glow_tower": "beam_tower_chain",
		"beam_heat_bursts": "beam_lasting_glow",
		"beam_glow_pillar": "beam_pillar_field",
	}
	for evolution_id in completions:
		var completion := _abilities.get_upgrade(completions[evolution_id])
		assert_eq(completion.completes_evolution_id, evolution_id)
		assert_eq(completion.scope, AbilityUpgradeOption.Scope.EMBER_BEAM)


func test_glow_towers_burn_their_own_beams_with_every_form() -> void:
	for form in _forms():
		var stats := _stats("beam_glow_tower", form)
		var carriers := BeamCarriers.new()
		var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(100, 0), 10.0)]

		var hits := _run(carriers, 300, Vector2.ZERO, Vector2.INF, enemies, stats)

		assert_eq(carriers.get_towers().size(), 1, "Form %d" % form)
		assert_false(hits.is_empty(), "Form %d" % form)
		for hit in hits:
			assert_eq(hit.source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)


func test_towers_stay_at_most_count_and_burn_out_after_their_window() -> void:
	var tower := _evolution("beam_glow_tower")
	var stats := _stats("beam_glow_tower", EmberBeamTalents.Form.NONE)
	var carriers := BeamCarriers.new()
	var none: Array[TargetCandidate] = []
	var most := 0
	for frame in ceili(tower.interval_ms * 4.0 / FRAME_MS):
		_run(carriers, 1, Vector2(frame, 0), Vector2.INF, none, stats)
		most = maxi(most, carriers.get_towers().size())
		assert_lte(carriers.get_towers().size(), tower.count)
	assert_eq(most, tower.count, "12 s brennen, 6 s Takt: zwei zugleich")


func test_the_tower_chain_burns_the_lines_between_towers() -> void:
	var chain := _evolution("beam_tower_chain")
	var stats := _stats("beam_tower_chain", EmberBeamTalents.Form.NONE)
	var carriers := BeamCarriers.new()
	var none: Array[TargetCandidate] = []
	_run(carriers, 1, Vector2.ZERO, Vector2.INF, none, stats)
	_run(carriers, ceili(chain.interval_ms / FRAME_MS), Vector2(400, 0), Vector2.INF, none, stats)
	assert_eq(carriers.get_towers().size(), 2)
	var on_line: Array[TargetCandidate] = [TargetCandidate.create("line", Vector2(200, 5), 10.0)]

	var hits := _run(
		carriers,
		ceili(stats.cooldown_ms / FRAME_MS) + 1,
		Vector2(400, 0),
		Vector2.INF,
		on_line,
		stats
	)

	var line_damage := 0.0
	for hit in hits:
		if (
			hit.meter_source != null
			and hit.meter_source.part_id == DamageMeterSource.PART_SIDE_BEAM
		):
			line_damage += hit.amount
	assert_almost_eq(line_damage, stats.damage_per_hit * chain.inside_damage_percent / 100.0, 0.001)


func test_heat_bursts_pause_and_start_hot() -> void:
	for evolution_id: String in ["beam_heat_bursts", "beam_lasting_glow"]:
		var bursts := _evolution(evolution_id)
		var carriers := BeamCarriers.new()
		var states: Array[BeamCarriers.Burst] = []
		for _frame in ceili((bursts.window_ms + bursts.interval_ms) * 1.5 / FRAME_MS):
			states.append(carriers.advance_burst(FRAME_MS, bursts))
		var paused := (
			BeamCarriers.Burst.PAUSED_KEEPING_HEAT
			if bursts.keeps_heat
			else BeamCarriers.Burst.PAUSED
		)
		assert_true(states.has(paused), evolution_id)
		assert_eq(states.count(BeamCarriers.Burst.STARTS_HOT), 1, evolution_id)
		assert_eq(states[0], BeamCarriers.Burst.BURNING, evolution_id)


func test_a_beam_ignites_with_full_heat_after_a_burst_pause() -> void:
	var spell := EmberBeamStartSpell.create(_config, 0)
	var stats := _stats("beam_heat_bursts", EmberBeamTalents.Form.NONE)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(100, 0), 10.0)]
	spell.ignites_full = true

	spell.channel(FRAME_MS, Vector2.ZERO, enemies, stats, _rng())

	assert_almost_eq(spell.get_heat_fraction(), 1.0, 0.001)
	assert_false(spell.ignites_full)


func test_a_glow_pillar_rises_under_the_target_with_every_form() -> void:
	for form in _forms():
		var stats := _stats("beam_glow_pillar", form)
		var carriers := BeamCarriers.new()
		var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(300, 0), 10.0)]

		var hits := _run(
			carriers,
			ceili(stats.cooldown_ms / FRAME_MS) + 1,
			Vector2.ZERO,
			enemies[0].position,
			enemies,
			stats
		)

		assert_eq(carriers.get_pillars().size(), 1, "Form %d" % form)
		assert_eq(carriers.get_pillars()[0].position, enemies[0].position)
		assert_false(hits.is_empty(), "Form %d" % form)
		var expected := stats.damage_per_hit * stats.spell_evolution.get_damage_factor()
		assert_almost_eq(hits[0].amount, expected, 0.001)


func test_a_pillar_field_rises_under_different_enemies_and_wanders_on() -> void:
	var field := _evolution("beam_pillar_field")
	var stats := _stats("beam_pillar_field", EmberBeamTalents.Form.NONE)
	var carriers := BeamCarriers.new()
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(300, 0), 10.0),
		TargetCandidate.create("b", Vector2(340, 0), 10.0),
		TargetCandidate.create("c", Vector2(380, 0), 10.0),
	]
	_run(carriers, 1, Vector2.ZERO, enemies[0].position, enemies, stats)
	assert_eq(carriers.get_pillars().size(), field.count)
	var survivors: Array[TargetCandidate] = [enemies[2]]

	_run(carriers, 10, Vector2.ZERO, Vector2.INF, survivors, stats)

	for pillar in carriers.get_pillars():
		assert_eq(pillar.target_id, "c")
	assert_eq(carriers.get_markers().size(), field.count)


func test_pillar_hits_carry_the_element_of_the_values() -> void:
	# Mit einer Wechsel-Rune hat der Strahl ein anderes Element; die Säulen tragen es mit.
	var stats := _stats("beam_glow_pillar", EmberBeamTalents.Form.NONE)
	stats.element = Element.Kind.FROST
	var carriers := BeamCarriers.new()
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(300, 0), 10.0)]

	var hits := _run(
		carriers,
		ceili(stats.cooldown_ms / FRAME_MS) + 1,
		Vector2.ZERO,
		enemies[0].position,
		enemies,
		stats
	)

	assert_false(hits.is_empty())
	for hit in hits:
		assert_eq(hit.element, Element.Kind.FROST)
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)
