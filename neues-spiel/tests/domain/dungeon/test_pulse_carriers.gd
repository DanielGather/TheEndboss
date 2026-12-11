extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4 und 15, Etappe B2): die Entwicklungen des
# Pulsschlags. Pulssteine pulsen bei jedem Wurf mit (Steinkreis: mehr, wenn du drin stehst),
# Schrittpuls macht die Abklingzeit beim Laufen frei (im Stand doppelt so lang), Fernpuls verlegt
# jeden zweiten Puls zur größten Gruppe (Pulsregen: dort zusätzlich ein Träger). Träger-Pulse
# haben die volle Gestalt jeder Form, zählen aber nicht als eigener Wurf (Taktgefühl, Dreiklang,
# Glutstau).

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const PULSE_EVOLUTIONS: Array[String] = ["pulse_stone", "pulse_step_pulse", "pulse_far_pulse"]
const FRAME_MS: float = 16.0

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _config: PulseConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_config = load(CONFIG_PATH) as PulseConfig


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _stats(
	evolution_id: String, talents: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	var upgrades: Array[AbilityUpgradeEffect] = []
	if not evolution_id.is_empty():
		upgrades.append(_evolution(evolution_id))
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		upgrades,
		null,
		talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _enemy(enemy_id: String, at: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, at, 0.0)


func _forms() -> Array[AbilityUpgradeEffect]:
	var roller := FireRollerEffect.new()
	roller.reach_percent = 60.0
	var implosion := ImplosionEffect.new()
	implosion.pull_px = 50.0
	implosion.center_radius_percent = 40.0
	implosion.center_damage_percent = 50.0
	implosion.center_delay_ms = 150.0
	var twin := TwinPulseEffect.new()
	twin.pulse_count = 2
	twin.delay_ms = 250.0
	twin.damage_percent = 60.0
	return [roller, implosion, twin] as Array[AbilityUpgradeEffect]


func test_a_pulse_run_gets_the_three_pulse_evolutions_and_their_completions() -> void:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.PULSE,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)
	assert_eq(offer, PULSE_EVOLUTIONS)
	var completions: Dictionary[String, String] = {
		"pulse_stone": "pulse_stone_circle",
		"pulse_step_pulse": "pulse_march_beat",
		"pulse_far_pulse": "pulse_pulse_rain",
	}
	for evolution_id in completions:
		var completion := _abilities.get_upgrade(completions[evolution_id])
		assert_eq(completion.completes_evolution_id, evolution_id)
		assert_eq(completion.scope, AbilityUpgradeOption.Scope.PULSE)
		var effect := completion.effect as SpellEvolutionEffect
		assert_true(effect.is_completion)
		assert_eq(effect.carrier, _evolution(evolution_id).carrier)


func test_stones_come_in_their_beat_up_to_their_limit_and_pulse_with_each_throw() -> void:
	var stone := _evolution("pulse_stone")
	var carriers := PulseCarriers.new()
	var frames_per_stone := ceili(stone.interval_ms / FRAME_MS)
	for index in stone.count + 2:
		for _frame in frames_per_stone:
			carriers.advance(FRAME_MS, Vector2(index * 100.0, 0.0), stone)

	assert_eq(carriers.get_stones().size(), stone.count)
	assert_eq(carriers.get_stones()[0], Vector2(200.0, 0.0), "die ältesten verschwinden")
	var strikes := carriers.on_throw(Vector2.ZERO, [], stone)
	assert_eq(strikes.size(), stone.count)
	for strike in strikes:
		assert_almost_eq(strike.damage_factor, stone.damage_percent / 100.0, 0.0001)
	assert_eq(carriers.get_markers().size(), stone.count)


func test_the_stone_circle_hits_harder_while_you_stand_inside() -> void:
	var circle := _evolution("pulse_stone_circle")
	var carriers := PulseCarriers.new()
	var frames_per_stone := ceili(circle.interval_ms / FRAME_MS)
	for index in circle.count:
		var at := Vector2.from_angle(TAU * index / circle.count) * 150.0
		for _frame in frames_per_stone:
			carriers.advance(FRAME_MS, at, circle)

	var inside := carriers.on_throw(Vector2.ZERO, [], circle)
	var outside := carriers.on_throw(Vector2(600.0, 0.0), [], circle)

	assert_almost_eq(inside[0].damage_factor, circle.inside_damage_percent / 100.0, 0.0001)
	assert_almost_eq(outside[0].damage_factor, circle.damage_percent / 100.0, 0.0001)


func test_step_pulse_doubles_the_cooldown_and_counts_full_steps() -> void:
	var step := _evolution("pulse_step_pulse")
	assert_almost_eq(_stats("pulse_step_pulse").cooldown_ms, _stats("").cooldown_ms * 2.0, 0.001)
	var carriers := PulseCarriers.new()
	carriers.advance(FRAME_MS, Vector2.ZERO, step)

	assert_eq(carriers.advance(FRAME_MS, Vector2(step.step_px - 1.0, 0.0), step), 0)
	assert_eq(carriers.advance(FRAME_MS, Vector2(step.step_px + 1.0, 0.0), step), 1)
	assert_eq(carriers.advance(FRAME_MS, Vector2(step.step_px * 3.5, 0.0), step), 2)
	assert_eq(carriers.advance(FRAME_MS, Vector2(step.step_px * 3.5, 0.0), step), 0, "im Stand")


func test_far_pulse_moves_every_second_throw_to_the_biggest_group() -> void:
	var far := _evolution("pulse_far_pulse")
	var carriers := PulseCarriers.new()
	carriers.group_radius_px = 80.0
	var enemies: Array[TargetCandidate] = [
		_enemy("lone", Vector2(-200.0, 0.0)),
		_enemy("a", Vector2(300.0, 0.0)),
		_enemy("b", Vector2(320.0, 0.0)),
		_enemy("far", Vector2(900.0, 0.0)),
	]

	var first := carriers.own_origin(Vector2.ZERO, enemies, far)
	var second := carriers.own_origin(Vector2.ZERO, enemies, far)

	assert_eq(first, Vector2.ZERO)
	assert_eq(second, Vector2(300.0, 0.0))
	assert_eq(carriers.on_throw(Vector2.ZERO, enemies, far).size(), 0, "verlegt, kein Träger")


func test_pulse_rain_keeps_every_throw_and_adds_a_carrier_at_the_group() -> void:
	var rain := _evolution("pulse_pulse_rain")
	var carriers := PulseCarriers.new()
	carriers.group_radius_px = 80.0
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(300.0, 0.0))]

	assert_eq(carriers.own_origin(Vector2.ZERO, enemies, rain), Vector2.ZERO)
	var strikes := carriers.on_throw(Vector2.ZERO, enemies, rain)

	assert_eq(strikes.size(), 1)
	assert_eq(strikes[0].origin, Vector2(300.0, 0.0))
	assert_almost_eq(strikes[0].damage_factor, rain.damage_percent / 100.0, 0.0001)
	assert_eq(carriers.get_reach_origins(Vector2.ZERO, enemies, rain), [Vector2(300.0, 0.0)])


func test_a_carrier_pulse_has_every_form_but_counts_as_no_own_throw() -> void:
	for form in _forms():
		var label: String = form.get_script().get_global_name()
		var stats := _stats("pulse_stone", [form] as Array[AbilityUpgradeEffect])
		var spell := PulseStartSpell.create(_config, 0)
		spell.note_figure_position(Vector2.ZERO)
		var stone_at := Vector2(1000.0, 0.0)
		var enemies: Array[TargetCandidate] = [_enemy("near_stone", stone_at + Vector2(20.0, 0.0))]

		spell.is_carrier_strike = true
		var hits := spell.strike(stats, stone_at, "", enemies, _rng())
		spell.is_carrier_strike = false

		assert_eq(hits.size(), 1, label)
		assert_eq(hits[0].target_id, "near_stone", label)
		assert_eq([spell._pulse_count, spell._cast_count, spell._missed_pulses], [0, 0, 0], label)
		for _frame in 40:
			for fired in spell.advance_pulses(FRAME_MS, enemies):
				assert_eq(fired.center, stone_at, "%s: weitere Pulse bleiben am Stein" % label)
		assert_eq(spell._pulse_count, 0, label)


func test_an_enemy_near_a_stone_lets_the_pulse_fire() -> void:
	var stats := _stats("pulse_stone")
	var spell := PulseStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [_enemy("near_stone", Vector2(1000.0, 0.0))]
	var no_target := DungeonConfig.NoTargetCooldown.PAUSE

	assert_null(spell.plan_cast(FRAME_MS, Vector2.ZERO, enemies, stats, no_target))
	spell.reach_origins = [Vector2(1000.0, 0.0)]
	var fired: TargetCandidate = null
	for _frame in 400:
		fired = spell.plan_cast(FRAME_MS, Vector2.ZERO, enemies, stats, no_target)
		if fired != null:
			break
	assert_not_null(fired)
