extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.2, Etappe 4): der Pulsschlag als Start-Zauber im Dungeon. Er
# pulst nur mit einem Gegner im Kreis, trifft jeden im Kreis, in der Mitte voll und am Rand mit
# `edge_damage_percent`; der Radius wächst mit dem Wirkungsbereich und den Flächen-Zuschlägen. Ein
# Puls würfelt den Krit einmal. Werte aus der echten Config nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
## Angriffsschaden und Basiswert: der Schaden in der Mitte ist `base_damage_factor` mal 10.
const ATTACK_DAMAGE: float = 10.0

var _config: PulseConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig


func _stats(
	crit_chance: float = 0.0, area_of_effect: float = 0.0, effects: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(
		ATTACK_DAMAGE, crit_chance, 2.0, 0.0, 0.0, ATTACK_DAMAGE
	)
	character.area_of_effect = area_of_effect
	return AbilityStats.compute(_config, character, effects)


func _rng(seed_value: int = 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _plan(
	spell: PulseStartSpell, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> TargetCandidate:
	return spell.plan_cast(
		16.0, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE
	)


func test_it_is_the_pulse() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var abilities := DungeonAbilitiesConfig.new()
	abilities.pulse = _config

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.PULSE)
	assert_eq(spell.get_source_id(), AbilityHit.SOURCE_PULSE)
	assert_same(spell.get_ability_def(abilities), _config)
	assert_true(DungeonAbility.can_be_start_spell(DungeonAbility.Id.PULSE))


func test_it_pulses_only_with_an_enemy_in_its_radius() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var outside: Array[TargetCandidate] = [
		TargetCandidate.create("far", Vector2(_config.base_radius_px + 15.0, 0.0), 10.0)
	]

	assert_null(_plan(spell, outside, _stats()))
	assert_null(_plan(spell, [] as Array[TargetCandidate], _stats()))

	var inside: Array[TargetCandidate] = [
		TargetCandidate.create("near", Vector2(_config.base_radius_px + 5.0, 0.0), 10.0)
	]
	var target := _plan(spell, inside, _stats())
	assert_eq(target.id, "near", "der Rand des Gegners ragt in den Kreis")
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), _config.base_cooldown_ms, 0.001)


func test_the_radius_grows_with_the_area_of_effect() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("e", Vector2(_config.base_radius_px * 1.15, 0.0))
	]

	assert_null(_plan(spell, enemies, _stats()))
	assert_almost_eq(spell.get_radius(_stats(0.0, 0.2)), _config.base_radius_px * 1.2, 0.001)
	assert_not_null(_plan(spell, enemies, _stats(0.0, 0.2)))


func test_the_radius_grows_with_area_bonuses_like_wide_flames() -> void:
	var bonus := AreaBonusEffect.new()
	bonus.percent = 20.0
	var effects: Array[AbilityUpgradeEffect] = [bonus]

	var radius := PulseStartSpell.create(_config, 0).get_radius(_stats(0.0, 0.1, effects))

	assert_almost_eq(radius, _config.base_radius_px * (1.0 + 0.2 + 0.1), 0.001)


func test_damage_in_the_middle_and_at_the_edge() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var radius := _config.base_radius_px
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("middle", Vector2(5.0, 0.0), 10.0),
		TargetCandidate.create("half", Vector2(radius / 2.0 + 10.0, 0.0), 10.0),
		TargetCandidate.create("edge", Vector2(0.0, radius + 10.0), 10.0),
		TargetCandidate.create("outside", Vector2(0.0, -radius - 11.0), 10.0),
	]

	var hits := spell.strike(_stats(), Vector2.ZERO, "middle", enemies, _rng())

	var full := ATTACK_DAMAGE * _config.base_damage_factor
	var edge := _config.edge_damage_percent / 100.0
	assert_eq(hits.size(), 3)
	assert_eq(hits[0].target_id, "middle")
	assert_almost_eq(hits[0].amount, full, 0.0001)
	assert_eq(hits[1].target_id, "half")
	assert_almost_eq(hits[1].amount, full * (1.0 + edge) / 2.0, 0.0001)
	assert_eq(hits[2].target_id, "edge")
	assert_almost_eq(hits[2].amount, full * edge, 0.0001)


func test_the_hits_belong_to_the_pulse_and_are_fire() -> void:
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("e", Vector2(20.0, 0.0))]

	var hits := PulseStartSpell.create(_config, 0).strike(
		_stats(), Vector2.ZERO, "e", enemies, _rng()
	)

	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_PULSE)
	assert_eq(hits[0].element, Element.Kind.FIRE)


func test_a_pulse_rolls_its_crit_once_for_all_its_hits() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2.ZERO),
		TargetCandidate.create("b", Vector2(-60.0, 0.0)),
		TargetCandidate.create("c", Vector2(0.0, 120.0)),
	]
	var rng := _rng(7)
	var crit_pulses := 0

	for pulse in 40:
		var hits := spell.strike(_stats(0.5), Vector2.ZERO, "a", enemies, rng)
		assert_eq(hits.size(), 3)
		for hit in hits:
			assert_eq(hit.is_crit, hits[0].is_crit, "ein Krit-Wurf je Puls")
		if hits[0].is_crit:
			crit_pulses += 1
			assert_almost_eq(
				hits[0].amount, ATTACK_DAMAGE * _config.base_damage_factor * 2.0, 0.0001
			)

	assert_gt(crit_pulses, 0)
	assert_lt(crit_pulses, 40)


func test_after_a_blink_the_next_pulse_is_critical() -> void:
	var spell := PulseStartSpell.create(_config, 1)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("e", Vector2(20.0, 0.0))]
	spell.on_blink()

	assert_true(spell.strike(_stats(), Vector2.ZERO, "e", [], _rng()).is_empty())
	var blinked := spell.strike(_stats(), Vector2.ZERO, "e", enemies, _rng())
	var normal := spell.strike(_stats(), Vector2.ZERO, "e", enemies, _rng())

	assert_true(blinked[0].is_crit, "ein leerer Puls verbraucht das Blinkfeuer nicht")
	assert_false(normal[0].is_crit)


func test_the_last_pulse_is_kept_for_the_display() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	assert_null(spell.get_last_pulse())

	spell.strike(_stats(), Vector2(3.0, 4.0), "e", [], _rng())

	assert_eq(spell.get_last_pulse().center, Vector2(3.0, 4.0))
	assert_almost_eq(spell.get_last_pulse().radius, _config.base_radius_px, 0.001)
