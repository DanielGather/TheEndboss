extends GutTest

# Neu (PRD Talentbäume der Zauber 5, Etappe 4): die Kettenblitz-Talente der Ränge 6 und 8 und was
# sie mit den Formen tun: Kettenreaktion, Überlast (auch mit Weltendonner), Restladung (einmal je
# Wurf), Sturmlauf und Auge des Sturms. Die Formen selbst prüft test_chain_lightning_forms.gd; die
# erwarteten Werte kommen aus den Feldern der Effekte und der echten Config des Kettenblitzes.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const BASE_DAMAGE: float = 10.0

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _stats(
	talents: Array[AbilityUpgradeEffect], crit_chance: float = 0.0
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(BASE_DAMAGE, crit_chance, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


## `count` Gegner in einer Reihe im Abstand `gap` ab x = 100; die Indizes in `shocked` sind
## geschockt.
func _row(count: int, gap: float, shocked: Array[int] = []) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(
			TargetCandidate.create(
				"e%d" % index, Vector2(100.0 + index * gap, 0.0), 0.0, shocked.has(index)
			)
		)
	return enemies


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _first_damage() -> float:
	return BASE_DAMAGE * _config.base_damage_factor


## Ein Kettenblitz, dessen Figur an `position` steht (seit dem letzten Bild still).
func _spell_at(position: Vector2) -> ChainLightningStartSpell:
	var spell := ChainLightningStartSpell.create(_config, 0)
	spell.note_figure_position(position)
	spell.note_figure_position(position)
	return spell


## Alle Treffer eines Wurfs: die sofortigen und die, die danach in Bildern von `step_ms` kommen,
## höchstens `max_frames` Bilder lang.
func _strike_all(
	spell: ChainLightningStartSpell,
	stats: EffectiveAbilityStats,
	enemies: Array[TargetCandidate],
	step_ms: float = 1.0,
	max_frames: int = 0
) -> Array[AbilityHit]:
	var hits := spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())
	for _frame in max_frames:
		hits.append_array(spell.advance_ground(step_ms, enemies))
	return hits


func _count_on(hits: Array[AbilityHit], target_id: String) -> int:
	return hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == target_id).size()


## Kettenreaktion: Sterben Getroffene, springt die Kette im nächsten Bild vom Ende weiter, je Toter
## einmal, mit dem Sprung-Faktor, höchstens so oft wie das Talent erlaubt.
func test_chain_reaction_jumps_on_for_every_kill() -> void:
	var reaction := ChainReactionEffect.new()
	var spell := _spell_at(Vector2.ZERO)
	var enemies := _row(4 + reaction.max_extra_jumps + 2, 50.0)
	var hits := spell.strike(
		_stats([reaction] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", enemies, _rng()
	)
	var survivors := enemies.filter(
		func(enemy: TargetCandidate) -> bool: return enemy.id != "e1" and enemy.id != "e2"
	)
	var alive: Array[TargetCandidate] = []
	alive.assign(survivors)

	var jumps := spell.advance_ground(16.0, alive)
	var later := spell.advance_ground(16.0, alive)

	assert_eq(hits.size(), 1 + _config.jump_count)
	assert_eq(jumps.size(), 2, "zwei Tote")
	assert_eq(jumps[0].target_id, "e4")
	assert_eq(jumps[1].target_id, "e5")
	var factor := _config.jump_damage_percent / 100.0
	assert_almost_eq(jumps[0].amount, hits[-1].amount * factor, 0.0001)
	assert_almost_eq(jumps[1].amount, hits[-1].amount * factor * factor, 0.0001)
	assert_eq(jumps[0].source_ability_id, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_true(later.is_empty())


## Kettenreaktion: höchstens so viele Sprünge mehr, wie das Talent erlaubt.
func test_chain_reaction_is_capped_per_cast() -> void:
	var reaction := ChainReactionEffect.new()
	var spell := _spell_at(Vector2.ZERO)
	var enemies := _row(1 + _config.jump_count + 10, 50.0)
	spell.strike(
		_stats([reaction] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "e0", enemies, _rng()
	)
	var alive: Array[TargetCandidate] = []
	alive.assign(enemies.slice(1 + _config.jump_count))

	assert_eq(spell.advance_ground(16.0, alive).size(), reaction.max_extra_jumps)


## Überlast: Trifft ein Wurf höchstens so viele Gegner, macht jeder Treffer mehr; trifft er mehr,
## nicht.
func test_overload_strengthens_casts_that_hit_few_enemies() -> void:
	var overload := ChainOverloadEffect.new()
	var stats := _stats([overload] as Array[AbilityUpgradeEffect])

	var few := _strike_all(_spell_at(Vector2.ZERO), stats, _row(2, 50.0))
	var many := _strike_all(_spell_at(Vector2.ZERO), stats, _row(4, 50.0))

	var factor := 1.0 + overload.damage_percent / 100.0
	assert_almost_eq(few[0].amount, _first_damage() * factor, 0.0001)
	assert_almost_eq(
		few[1].amount, _first_damage() * factor * _config.jump_damage_percent / 100.0, 0.0001
	)
	assert_almost_eq(many[0].amount, _first_damage(), 0.0001)


## Restladung: Ein Wurf ohne Krit verkürzt die laufende Abklingzeit um den Anteil der vollen; einer
## mit Krit nicht.
func test_residual_charge_shortens_the_cooldown_after_a_cast_without_crit() -> void:
	var residual := ResidualChargeEffect.new()
	var stats := _stats([residual] as Array[AbilityUpgradeEffect])
	var crit_stats := _stats([residual] as Array[AbilityUpgradeEffect], 1.0)
	var spell := _spell_at(Vector2.ZERO)
	var crit_spell := _spell_at(Vector2.ZERO)
	spell.get_cooldown().start_ms(stats.cooldown_ms)
	crit_spell.get_cooldown().start_ms(stats.cooldown_ms)

	spell.strike(stats, Vector2.ZERO, "e0", _row(3, 50.0), _rng())
	crit_spell.strike(crit_stats, Vector2.ZERO, "e0", _row(3, 50.0), _rng())

	assert_almost_eq(
		spell.get_cooldown().get_remaining_ms(),
		stats.cooldown_ms * (1.0 - residual.cooldown_percent / 100.0),
		0.0001
	)
	assert_almost_eq(crit_spell.get_cooldown().get_remaining_ms(), stats.cooldown_ms, 0.0001)


## Sturmlauf: Nach einem Blink ist der nächste Wurf sofort bereit; ohne das Talent nicht.
func test_storm_run_makes_the_next_cast_ready_after_a_blink() -> void:
	var stats := _stats([StormRunEffect.new()] as Array[AbilityUpgradeEffect])
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var spell := _spell_at(Vector2.ZERO)
	var plain_spell := _spell_at(Vector2.ZERO)
	var enemies := _row(1, 50.0)
	for each_spell: ChainLightningStartSpell in [spell, plain_spell]:
		each_spell.get_cooldown().start_ms(stats.cooldown_ms)
		each_spell.on_blink()

	var target := spell.plan_cast(
		1.0, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE
	)
	var plain_target := plain_spell.plan_cast(
		1.0, Vector2.ZERO, enemies, plain, DungeonConfig.NoTargetCooldown.CONTINUE
	)

	assert_not_null(target)
	assert_null(plain_target)


## Auge des Sturms: Im Stand hat die Kette einen Sprung mehr, in Bewegung nicht.
func test_eye_of_the_storm_adds_a_jump_while_standing() -> void:
	var eye := EyeOfStormEffect.new()
	var stats := _stats([eye] as Array[AbilityUpgradeEffect])
	var enemies := _row(1 + _config.jump_count + 3, 50.0)
	var moving := ChainLightningStartSpell.create(_config, 0)
	moving.note_figure_position(Vector2.ZERO)
	moving.note_figure_position(Vector2(5.0, 0.0))

	var standing_hits := _spell_at(Vector2.ZERO).strike(stats, Vector2.ZERO, "e0", enemies, _rng())
	var moving_hits := moving.strike(stats, Vector2.ZERO, "e0", enemies, _rng())

	assert_eq(standing_hits.size(), 1 + _config.jump_count + eye.extra_jumps)
	assert_eq(moving_hits.size(), 1 + _config.jump_count)


## Restladung zählt einmal je geplantem Wurf: Kopien (Instabil, Zauberecho) verkürzen nicht noch
## einmal.
func test_residual_charge_counts_once_per_planned_cast() -> void:
	var residual := ResidualChargeEffect.new()
	var stats := _stats([residual] as Array[AbilityUpgradeEffect])
	var spell := _spell_at(Vector2.ZERO)
	spell.get_cooldown().start_ms(stats.cooldown_ms)

	spell.strike(stats, Vector2.ZERO, "e0", _row(3, 50.0), _rng())
	spell.strike(stats, Vector2.ZERO, "e0", _row(3, 50.0), _rng())

	assert_almost_eq(
		spell.get_cooldown().get_remaining_ms(),
		stats.cooldown_ms * (1.0 - residual.cooldown_percent / 100.0),
		0.0001
	)


## Überlast zählt alle Gegner des Wurfs, auch die im Umkreis des Weltendonners.
func test_overload_counts_the_enemies_around_the_world_thunder() -> void:
	var talents: Array[AbilityUpgradeEffect] = [
		ThunderboltEffect.new(), ChainOverloadEffect.new(), WorldThunderEffect.new()
	]
	var alone: Array[TargetCandidate] = [TargetCandidate.create("e0", Vector2(100.0, 0.0))]
	var crowd: Array[TargetCandidate] = [
		TargetCandidate.create("e0", Vector2(100.0, 0.0)),
		TargetCandidate.create("a", Vector2(130.0, 0.0)),
		TargetCandidate.create("b", Vector2(70.0, 0.0)),
	]

	var alone_hits := _strike_all(_spell_at(Vector2.ZERO), _stats(talents), alone)
	var crowd_hits := _strike_all(_spell_at(Vector2.ZERO), _stats(talents), crowd)

	var factor := 1.0 + (talents[1] as ChainOverloadEffect).damage_percent / 100.0
	assert_almost_eq(alone_hits[0].amount, _first_damage() * factor, 0.0001)
	assert_almost_eq(crowd_hits[0].amount, _first_damage(), 0.0001, "drei Gegner")
