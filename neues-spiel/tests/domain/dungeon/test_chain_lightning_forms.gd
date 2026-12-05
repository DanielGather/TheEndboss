extends GutTest

# Neu (PRD Talentbäume der Zauber 5, Etappe 4): die Kettenblitz-Talente der Ränge 4 bis 8 im
# Dungeon, je Form eigene Tests (Wanderfunke, Donnerkeil, Gewitterwand mit Vertiefung und
# Meisterkarte), dazu Kettenreaktion, Überlast, Restladung, Sturmlauf und Auge des Sturms. Die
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


## Wanderfunke: Jeder Sprung kommt einen Schritt nach dem vorigen und macht den Verlust weniger;
## die Kette endet, sobald ein Sprung unter das Ende fiele (aus den Feldern nachgerechnet).
func test_wandering_spark_jumps_slowly_and_ends_below_its_end_share() -> void:
	var spark := WanderingSparkEffect.new()
	var stats := _stats([spark] as Array[AbilityUpgradeEffect])
	var factor := 1.0 - spark.loss_percent / 100.0
	var expected_jumps := floori(log(spark.end_percent / 100.0) / log(factor))
	var spell := _spell_at(Vector2(-500.0, 0.0))
	var enemies := _row(expected_jumps + 5, 50.0)

	var first_hits := spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())
	var early := spell.advance_ground(spark.step_ms - 1.0, enemies)
	var second := spell.advance_ground(1.0, enemies)
	var rest: Array[AbilityHit] = []
	for _frame in expected_jumps * 2:
		rest.append_array(spell.advance_ground(spark.step_ms, enemies))

	assert_eq(first_hits.size(), 1, "nur der erste Einschlag sofort")
	assert_true(early.is_empty())
	assert_eq(second.size(), 1)
	assert_almost_eq(second[0].amount, _first_damage() * factor, 0.0001)
	assert_eq(1 + second.size() + rest.size(), 1 + expected_jumps)
	var last := rest[-1].amount
	assert_true(last >= _first_damage() * spark.end_percent / 100.0)
	assert_true(last * factor < _first_damage() * spark.end_percent / 100.0, "endet unter 20 %")


## Wanderfunke mit Leitfähig in einer geschockten Gruppe: kein Verlust, die Obergrenze hält ihn auf.
func test_wandering_spark_without_loss_stops_at_its_cap() -> void:
	var spark := WanderingSparkEffect.new()
	var shocked: Array[int] = []
	for index in spark.max_jumps + 10:
		shocked.append(index)
	var enemies := _row(spark.max_jumps + 10, 50.0, shocked)
	var stats := _stats([ConductiveEffect.new(), spark] as Array[AbilityUpgradeEffect])

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, enemies, spark.step_ms, 100)

	assert_eq(hits.size(), 1 + spark.max_jumps)
	assert_almost_eq(hits[-1].amount, _first_damage(), 0.0001)


## Dauerläufer: Der Wanderfunke endet erst unter dem kleineren Ende.
func test_endurance_lets_the_wandering_spark_run_longer() -> void:
	var spark := WanderingSparkEffect.new()
	var endurance := ChainEnduranceEffect.new()
	var factor := 1.0 - spark.loss_percent / 100.0
	var expected_jumps := floori(log(endurance.end_percent / 100.0) / log(factor))
	var stats := _stats([spark, endurance] as Array[AbilityUpgradeEffect])

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, _row(40, 50.0), spark.step_ms, 100)

	assert_eq(hits.size(), 1 + expected_jumps)


## Verzweigung (und Auge des Sturms) geben dem Wanderfunken Sprünge nach seinem Ende.
func test_extra_jumps_follow_the_end_of_the_wandering_spark() -> void:
	var spark := WanderingSparkEffect.new()
	var fork := ExtraJumpsEffect.new()
	fork.extra_jumps = 2
	var factor := 1.0 - spark.loss_percent / 100.0
	var expected_jumps := floori(log(spark.end_percent / 100.0) / log(factor)) + fork.extra_jumps
	var stats := _stats([spark, fork] as Array[AbilityUpgradeEffect])

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, _row(40, 50.0), spark.step_ms, 100)

	assert_eq(hits.size(), 1 + expected_jumps)


## Meisterkarte Endlosfunke: springt auch auf getroffene Gegner (nie auf den, auf dem er ist), bis
## er unter das Ende fällt; Stufe 2 verliert weniger.
func test_endless_spark_jumps_back_onto_struck_enemies() -> void:
	var spark := WanderingSparkEffect.new()
	var endless := EndlessSparkEffect.new()
	endless.loss_percent = 7.0
	var factor := 1.0 - endless.loss_percent / 100.0
	var expected_jumps := floori(log(spark.end_percent / 100.0) / log(factor))
	var stats := _stats([spark, endless] as Array[AbilityUpgradeEffect])

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, _row(3, 50.0), spark.step_ms, 100)

	assert_eq(hits.size(), 1 + expected_jumps)
	for index in range(1, hits.size()):
		assert_ne(hits[index].target_id, hits[index - 1].target_id, "nie auf sich selbst")


## Donnerkeil: kein Sprung; jeder Sprung, den er hätte, schlägt mit seinem Anteil im ersten Ziel
## ein.
func test_thunderbolt_strikes_the_first_target_instead_of_jumping() -> void:
	var bolt := ThunderboltEffect.new()

	var hits := _strike_all(
		_spell_at(Vector2.ZERO), _stats([bolt] as Array[AbilityUpgradeEffect]), _row(4, 50.0)
	)

	assert_eq(hits.size(), 1 + _config.jump_count)
	assert_eq(_count_on(hits, "e0"), hits.size())
	for index in range(1, hits.size()):
		assert_almost_eq(hits[index].amount, _first_damage() * bolt.strike_percent / 100.0, 0.0001)


## Hammerschlag: Jeder weitere Einschlag hat mehr Krit-Chance; mit einem großen Schritt trifft der
## zweite weitere sicher kritisch. Ohne Krits (Kalte Präzision) nie.
func test_hammer_blow_raises_the_crit_chance_of_each_further_strike() -> void:
	var hammer := HammerBlowEffect.new()
	hammer.crit_step_points = 50.0
	var talents: Array[AbilityUpgradeEffect] = [ThunderboltEffect.new(), hammer]
	var cold: Array[AbilityUpgradeEffect] = [NoCritEffect.new(), ThunderboltEffect.new(), hammer]

	var hits := _strike_all(_spell_at(Vector2.ZERO), _stats(talents), _row(1, 50.0))
	var cold_hits := _strike_all(_spell_at(Vector2.ZERO), _stats(cold), _row(1, 50.0))

	assert_false(hits[0].is_crit)
	assert_true(hits[2].is_crit, "100 % ab dem zweiten weiteren Einschlag")
	assert_true(hits[3].is_crit)
	for hit in cold_hits:
		assert_false(hit.is_crit)


## Meisterkarte Weltendonner: Jeder Einschlag des Donnerkeils trifft auch die Gegner im Umkreis.
func test_world_thunder_hits_around_the_first_target_with_every_strike() -> void:
	var thunder := WorldThunderEffect.new()
	thunder.damage_bonus_percent = 25.0
	var bolt := ThunderboltEffect.new()
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("e0", Vector2(100.0, 0.0)),
		TargetCandidate.create("near", Vector2(100.0 + thunder.radius_px - 1.0, 0.0)),
		TargetCandidate.create("far", Vector2(100.0 + thunder.radius_px + 1.0, 300.0)),
	]

	var hits := _strike_all(
		_spell_at(Vector2.ZERO), _stats([bolt, thunder] as Array[AbilityUpgradeEffect]), enemies
	)

	var near := hits.filter(func(hit: AbilityHit) -> bool: return hit.target_id == "near")
	assert_eq(near.size(), 1 + _config.jump_count, "einmal je Einschlag")
	assert_almost_eq(
		(near[0] as AbilityHit).amount,
		_first_damage() * (1.0 + thunder.damage_bonus_percent / 100.0),
		0.0001
	)
	assert_almost_eq(
		(near[1] as AbilityHit).amount,
		(
			_first_damage()
			* bolt.strike_percent
			/ 100.0
			* (1.0 + thunder.damage_bonus_percent / 100.0)
		),
		0.0001
	)
	assert_eq(_count_on(hits, "far"), 0)


## Gewitterwand: kein Sprung; die Linie von der Figur durch das Ziel trifft die Gegner dahinter bis
## zur Reichweite mit ihrem Anteil, nicht die daneben, davor oder dahinter außer Reichweite.
func test_thunder_wall_strikes_everyone_behind_the_target_on_its_line() -> void:
	var wall := ThunderWallEffect.new()
	var stats := _stats([wall] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("e0", Vector2(100.0, 0.0)),
		TargetCandidate.create("behind", Vector2(300.0, wall.width_px / 2.0 - 1.0)),
		TargetCandidate.create("aside", Vector2(200.0, wall.width_px)),
		TargetCandidate.create("back", Vector2(-100.0, 0.0)),
		TargetCandidate.create("beyond", Vector2(stats.range_px + 10.0, 0.0)),
	]

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, enemies)

	assert_eq(hits.size(), 2)
	assert_eq(hits[1].target_id, "behind")
	assert_almost_eq(hits[1].amount, _first_damage() * wall.damage_percent / 100.0, 0.0001)


## Breite Front: Die Linie ist breiter, und ihre Treffer legen den Zustand länger auf.
func test_broad_front_widens_the_wall_and_lengthens_its_shock() -> void:
	var wall := ThunderWallEffect.new()
	var front := BroadFrontEffect.new()
	var stats := _stats([wall, front] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("e0", Vector2(100.0, 0.0)),
		TargetCandidate.create(
			"aside", Vector2(200.0, wall.width_px * front.width_factor / 2.0 - 1.0)
		),
	]

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, enemies)
	var narrow := _strike_all(
		_spell_at(Vector2.ZERO), _stats([wall] as Array[AbilityUpgradeEffect]), enemies
	)

	assert_eq(hits.size(), 2)
	assert_eq(narrow.size(), 1)
	for hit in hits:
		assert_eq(hit.status_duration_factor, front.status_duration_factor)
	assert_eq(narrow[0].status_duration_factor, 1.0)


## Der Treffer der Linie hält den Schock am Gegner länger (Faktor auf die Dauer).
func test_a_longer_status_from_a_hit_lasts_longer_on_the_enemy() -> void:
	var status_config := (
		load("res://src/config/combat/status_effect_config.tres") as StatusEffectConfig
	)
	var hit := AbilityHit.create("1", 10.0)
	hit.element = Element.Kind.LIGHTNING
	var plain := StatusParams.for_hit(status_config, hit, 1.0)
	hit.status_duration_factor = 2.0
	var longer := StatusParams.for_hit(status_config, hit, 1.0)
	longer.extend_duration(hit.status_duration_factor)

	assert_almost_eq(longer.duration_factor, plain.duration_factor * 2.0, 0.0001)


## Meisterkarte Sturmwand: Die Linie geht in beide Richtungen und macht ihren Anteil.
func test_storm_wall_strikes_in_both_directions() -> void:
	var storm := StormWallEffect.new()
	storm.damage_percent = 85.0
	var stats := _stats([ThunderWallEffect.new(), storm] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("e0", Vector2(100.0, 0.0)),
		TargetCandidate.create("between", Vector2(50.0, 0.0)),
		TargetCandidate.create("back", Vector2(-100.0, 0.0)),
	]

	var hits := _strike_all(_spell_at(Vector2.ZERO), stats, enemies)

	assert_eq(hits.size(), 3)
	assert_eq(_count_on(hits, "back"), 1)
	assert_eq(_count_on(hits, "between"), 1)
	assert_almost_eq(hits[1].amount, _first_damage() * storm.damage_percent / 100.0, 0.0001)


## Rückschlag springt nur zurück, wenn der Blitz das erste Ziel verlassen hat: nicht beim
## Donnerkeil, wohl bei der Gewitterwand.
func test_backlash_needs_a_chain_that_left_the_first_target() -> void:
	var backlash := ReturnStrikeEffect.new()
	var bolt_stats := _stats([ThunderboltEffect.new(), backlash] as Array[AbilityUpgradeEffect])
	var wall_stats := _stats([ThunderWallEffect.new(), backlash] as Array[AbilityUpgradeEffect])

	var bolt := _strike_all(_spell_at(Vector2.ZERO), bolt_stats, _row(3, 50.0))
	var wall := _strike_all(_spell_at(Vector2.ZERO), wall_stats, _row(3, 50.0))

	assert_eq(bolt.size(), 1 + _config.jump_count)
	assert_eq(wall.size(), 4, "erstes Ziel, zwei in der Linie, Rückschlag")
	assert_eq(wall[-1].target_id, "e0")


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
