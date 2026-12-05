extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 5): die Pulsschlag-Talente der Ränge 1 bis 3 im
# Dungeon. Je Talent ein Test; die erwarteten Werte kommen aus den Feldern der Effekte und der
# echten Config des Pulsschlags, nicht aus dem Code des Zaubers.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
## Angriffsschaden und Basiswert: der Schaden in der Mitte ist `base_damage_factor` mal 10.
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001
const MAX_FRAMES: int = 200

var _config: PulseConfig
var _content: DungeonContent


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig
	_content = load(CONTENT_PATH) as DungeonContent


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config, _character(), [] as Array[AbilityUpgradeEffect], null, talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## Schaden in der Mitte ohne Talente (kein Krit: Krit-Chance 0).
func _center_damage() -> float:
	return ATTACK_DAMAGE * _config.base_damage_factor


## Ein Gegner ohne eigenen Trefferkreis, dessen Mitte `distance` rechts der Figur steht.
func _at(enemy_id: String, distance: float) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, Vector2(distance, 0.0), 0.0)


func _strike(
	spell: PulseStartSpell, stats: EffectiveAbilityStats, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	return spell.strike(stats, Vector2.ZERO, "", enemies, _rng())


func _push_effect() -> PulsePushEffect:
	var push := PulsePushEffect.new()
	push.push_px = 40.0
	return push


## Glutdruck (Rang 1): mehr Schaden für jeden Treffer des Pulses.
func test_glow_pressure_raises_the_damage_of_the_pulse() -> void:
	var glow_pressure := DamageBonusEffect.new()
	glow_pressure.percent = 10.0
	var enemies: Array[TargetCandidate] = [_at("mid", 0.0)]

	var hits := _strike(
		PulseStartSpell.create(_config, 0),
		_stats([glow_pressure] as Array[AbilityUpgradeEffect]),
		enemies
	)

	assert_almost_eq(
		hits[0].amount, _center_damage() * (1.0 + glow_pressure.percent / 100.0), TOLERANCE
	)


## Weiter Atem (Rang 1): Der Radius wächst wie mit jedem Flächen-Zuschlag; ein Gegner knapp hinter
## dem Radius der Config wird getroffen.
func test_wide_breath_widens_the_pulse() -> void:
	var wide_breath := AreaBonusEffect.new()
	wide_breath.percent = 12.0
	var stats := _stats([wide_breath] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)
	var expected_radius := (
		_config.base_radius_px * _character().get_area_factor(wide_breath.percent)
	)
	var beyond: Array[TargetCandidate] = [_at("beyond", _config.base_radius_px + 10.0)]

	assert_almost_eq(spell.get_radius(stats), expected_radius, TOLERANCE)
	assert_eq(_strike(spell, stats, beyond).size(), 1)
	assert_eq(_strike(spell, _stats([] as Array[AbilityUpgradeEffect]), beyond).size(), 0)


## Schubwelle (Rang 2): Jeder Getroffene wird von der Mitte weggestoßen; wer genau in der Mitte
## steht, hat keine Richtung.
func test_push_wave_pushes_every_hit_enemy_away() -> void:
	var push := _push_effect()
	var enemies: Array[TargetCandidate] = [
		_at("right", 60.0), TargetCandidate.create("up", Vector2(0.0, -80.0), 0.0), _at("mid", 0.0)
	]

	var hits := _strike(
		PulseStartSpell.create(_config, 0), _stats([push] as Array[AbilityUpgradeEffect]), enemies
	)

	assert_eq(hits[0].push, Vector2(push.push_px, 0.0))
	assert_eq(hits[1].push, Vector2(0.0, -push.push_px))
	assert_eq(hits[2].push, Vector2.ZERO)


## Mit der Rune Strudel zählen Zug und Stoß zusammen (der Zug ist höchstens der Abstand zur Mitte).
func test_push_wave_and_whirl_add_up() -> void:
	var push := _push_effect()
	var stats := _stats([push] as Array[AbilityUpgradeEffect])
	stats.area_shape = AreaShape.new()
	stats.area_shape.pull_px = 30.0
	var enemies: Array[TargetCandidate] = [_at("far", 100.0), _at("near", 10.0)]

	var hits := _strike(PulseStartSpell.create(_config, 0), stats, enemies)

	assert_almost_eq(hits[0].push.x, push.push_px - 30.0, TOLERANCE)
	assert_almost_eq(hits[1].push.x, push.push_px - 10.0, TOLERANCE)


## Kernhitze (Rang 2): Der Zustand aus der inneren Hälfte ist stärker; außen bleibt er.
func test_core_heat_strengthens_the_status_of_the_inner_half() -> void:
	var core_heat := CoreHeatEffect.new()
	core_heat.status_percent = 50.0
	var half := _config.base_radius_px / 2.0
	var enemies: Array[TargetCandidate] = [_at("inner", half), _at("outer", half + 1.0)]

	var hits := _strike(
		PulseStartSpell.create(_config, 0),
		_stats([core_heat] as Array[AbilityUpgradeEffect]),
		enemies
	)

	var factor := 1.0 + core_heat.status_percent / 100.0
	assert_almost_eq(hits[0].status_power_factor, factor, TOLERANCE)
	assert_almost_eq(hits[1].status_power_factor, 1.0, TOLERANCE)
	var status_config := _content.status_effects
	var inner_burn := StatusParams.for_hit(status_config, hits[0], 0.2)
	var outer_burn := StatusParams.for_hit(status_config, hits[1], 0.2)
	assert_eq(hits[0].element, Element.Kind.FIRE)
	assert_almost_eq(
		inner_burn.damage_per_s_percent,
		status_config.burn_base_damage_per_s_percent * 1.2 * factor,
		TOLERANCE
	)
	assert_almost_eq(
		outer_burn.damage_per_s_percent,
		status_config.burn_base_damage_per_s_percent * 1.2,
		TOLERANCE
	)


## Taktgefühl (Rang 2): Jeder dritte Puls ist größer; Würfe ohne Gegner im Kreis zählen nicht. Den
## großen Puls löst schon ein Gegner im großen Kreis aus.
func test_every_third_pulse_is_bigger() -> void:
	var beat := PulseBeatEffect.new()
	beat.every = 3
	beat.radius_percent = 50.0
	var stats := _stats([beat] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)
	var near: Array[TargetCandidate] = [_at("near", 20.0)]
	var big_radius := _config.base_radius_px * (1.0 + beat.radius_percent / 100.0)
	var only_in_big: Array[TargetCandidate] = [_at("far", _config.base_radius_px + 20.0)]

	var radii: Array[float] = []
	for _pulse in 2:
		_strike(spell, stats, near)
		radii.append(spell.get_last_pulse().radius)
	_strike(spell, stats, [] as Array[TargetCandidate])
	var planned := spell.plan_cast(
		16.0, Vector2.ZERO, only_in_big, stats, DungeonConfig.NoTargetCooldown.CONTINUE
	)
	var big_hits := _strike(spell, stats, only_in_big)
	radii.append(spell.get_last_pulse().radius)
	_strike(spell, stats, near)
	radii.append(spell.get_last_pulse().radius)

	assert_eq(
		radii,
		(
			[_config.base_radius_px, _config.base_radius_px, big_radius, _config.base_radius_px]
			as Array[float]
		)
	)
	assert_not_null(planned, "ein Gegner im großen Kreis löst den dritten Puls aus")
	assert_eq(big_hits.size(), 1)


## Randglut (Rang 3): Der Rand macht mehr als in der Config, dazwischen linear.
func test_edge_glow_raises_the_damage_at_the_edge() -> void:
	var edge_glow := EdgeGlowEffect.new()
	edge_glow.edge_damage_percent = 75.0
	var radius := _config.base_radius_px
	var enemies: Array[TargetCandidate] = [_at("edge", radius), _at("half", radius / 2.0)]

	var hits := _strike(
		PulseStartSpell.create(_config, 0),
		_stats([edge_glow] as Array[AbilityUpgradeEffect]),
		enemies
	)

	var edge := edge_glow.edge_damage_percent / 100.0
	assert_almost_eq(hits[0].amount, _center_damage() * edge, TOLERANCE)
	assert_almost_eq(hits[1].amount, _center_damage() * lerpf(1.0, edge, 0.5), TOLERANCE)
	assert_gt(edge_glow.edge_damage_percent, _config.edge_damage_percent)


## Die Talente gehen mit jeder Abwandlung der Werte mit (Zauberecho, Überladung, Ruhepol).
func test_the_talents_survive_every_adaptation_of_the_stats() -> void:
	var stats := _stats([_push_effect()] as Array[AbilityUpgradeEffect])

	assert_same(stats.with_damage_factor(0.5).pulse_talents, stats.pulse_talents)
	assert_same(stats.with_area_scale(1.5).pulse_talents, stats.pulse_talents)
	assert_eq(_stats([] as Array[AbilityUpgradeEffect]).pulse_talents.push_px, 0.0)


func _brandung_world() -> Dictionary:
	var horde := EnemyHorde.new()
	var applier := DungeonHitApplier.create(
		horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	return {"horde": horde, "applier": applier, "run": run}


func _spawn(horde: EnemyHorde, position: Vector2) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 100000.0
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := horde.spawn(enemy_def, position, _rng())
	enemy.has_entered_world = true
	return enemy


func _apply(world: Dictionary, hits: Array[AbilityHit]) -> void:
	(world["applier"] as DungeonHitApplier).apply(
		hits,
		Vector2(2500.0, 2500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		UnlockedAbilities.create(_content.abilities, UpgradeLimits.new()),
		world["run"] as DungeonRun
	)


## Brandung (Rang 3): Ein weggestoßener Gegner prallt gegen den nächsten hinter ihm; beide nehmen
## den Anteil seines Treffers.
func test_surf_hurts_both_when_a_pushed_enemy_hits_another() -> void:
	var surf := SurfImpactEffect.new()
	surf.damage_percent = 30.0
	var world := _brandung_world()
	var horde := world["horde"] as EnemyHorde
	var center := Vector2(500.0, 500.0)
	var pushed := _spawn(horde, center + Vector2(100.0, 0.0))
	var landing := 100.0 + _push_effect().push_px
	var behind := _spawn(horde, center + Vector2(landing + pushed.get_hitbox_radius(), 0.0))
	var stats := _stats([_push_effect(), surf] as Array[AbilityUpgradeEffect])
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create(str(pushed.id), pushed.position, 0.0)
	]
	var hp_before := [pushed.hp, behind.hp]

	var hits := PulseStartSpell.create(_config, 0).strike(stats, center, "", targets, _rng())
	_apply(world, hits)

	var impact := hits[0].amount * surf.damage_percent / 100.0
	assert_same(hits[0].get_impact(), surf)
	assert_almost_eq(hp_before[1] - behind.hp, impact, 0.01)
	assert_almost_eq(hp_before[0] - pushed.hp, hits[0].amount + impact, 0.01)


## In einer dichten Gruppe nimmt jeder Gegner höchstens einen Aufprall je Sperrzeit.
func test_surf_in_a_crowd_hurts_each_enemy_once() -> void:
	var surf := SurfImpactEffect.new()
	surf.damage_percent = 30.0
	var world := _brandung_world()
	var horde := world["horde"] as EnemyHorde
	var center := Vector2(500.0, 500.0)
	var enemies: Array[DungeonEnemy] = []
	var targets: Array[TargetCandidate] = []
	for index in 8:
		var enemy := _spawn(horde, center + Vector2(40.0 + index * 14.0, (index % 2) * 10.0))
		enemies.append(enemy)
		targets.append(TargetCandidate.create(str(enemy.id), enemy.position, 0.0))
	var hp_before: Array[float] = []
	for enemy in enemies:
		hp_before.append(enemy.hp)
	var stats := _stats([_push_effect(), surf] as Array[AbilityUpgradeEffect])

	var hits := PulseStartSpell.create(_config, 0).strike(stats, center, "", targets, _rng())
	_apply(world, hits)

	var largest_impact := _center_damage() * surf.damage_percent / 100.0
	var impacted := 0
	for index in enemies.size():
		var extra := hp_before[index] - enemies[index].hp - hits[index].amount
		assert_true(extra <= largest_impact + 0.01, "Gegner %d: %s" % [index, extra])
		if extra > 0.01:
			impacted += 1
	assert_gt(impacted, 0, "in der Gruppe prallen Gegner aufeinander")


func _thorns() -> ThornPulseEffect:
	var thorns := ThornPulseEffect.new()
	thorns.damage_percent = 50.0
	thorns.cooldown_ms = 1000.0
	return thorns


## Dornenschlag (Rang 3): Neuer Schaden an der Figur löst einen Puls aus, höchstens einen je
## Sperrzeit; ohne das Talent nie.
func test_thorn_strike_answers_damage_at_most_once_per_second() -> void:
	var thorns := _thorns()
	var talents := _stats([thorns] as Array[AbilityUpgradeEffect]).pulse_talents
	var spell := PulseStartSpell.create(_config, 0)

	assert_false(spell.take_thorn_pulse(16.0, 0, talents), "noch kein Schaden")
	assert_true(spell.take_thorn_pulse(16.0, 1, talents))
	assert_false(spell.take_thorn_pulse(16.0, 2, talents), "in der Sperrzeit")
	var answered := false
	var waited_ms := 0.0
	var damage_count := 2
	for _frame in MAX_FRAMES:
		waited_ms += 16.0
		damage_count += 1
		if spell.take_thorn_pulse(16.0, damage_count, talents):
			answered = true
			break
	assert_true(answered)
	assert_almost_eq(waited_ms, thorns.cooldown_ms, 16.0)
	var without := _stats([] as Array[AbilityUpgradeEffect]).pulse_talents
	assert_false(PulseStartSpell.create(_config, 0).take_thorn_pulse(16.0, 0, without))
	var plain := PulseStartSpell.create(_config, 0)
	plain.take_thorn_pulse(16.0, 0, without)
	assert_false(plain.take_thorn_pulse(16.0, 3, without))


## Der Puls des Dornenschlags macht den Anteil des Schadens, zählt nicht als Treffer für Auslöser
## (`is_minor_tick`), verbraucht kein Blinkfeuer und zählt nicht für Taktgefühl.
func test_the_thorn_pulse_is_no_cast() -> void:
	var thorns := _thorns()
	var beat := PulseBeatEffect.new()
	beat.every = 2
	beat.radius_percent = 50.0
	var stats := _stats([thorns, beat] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 1)
	spell.on_blink()
	var enemies: Array[TargetCandidate] = [_at("mid", 0.0)]

	var thorn_hits := spell.strike_thorns(stats, Vector2.ZERO, enemies, _rng())
	var thorn_radius := spell.get_last_pulse().radius
	var cast_hits := _strike(spell, stats, enemies)
	var first_radius := spell.get_last_pulse().radius
	_strike(spell, stats, enemies)

	assert_almost_eq(
		thorn_hits[0].amount, _center_damage() * thorns.damage_percent / 100.0, TOLERANCE
	)
	assert_false(thorn_hits[0].is_crit, "das Blinkfeuer bleibt für den Wurf")
	assert_true(thorn_hits[0].is_minor_tick)
	assert_eq(thorn_hits[0].source_ability_id, AbilityHit.SOURCE_PULSE)
	assert_eq(thorn_hits[0].element, Element.Kind.FIRE)
	assert_true(cast_hits[0].is_crit, "der erste Wurf nach dem Blink")
	assert_false(cast_hits[0].is_minor_tick)
	assert_eq(thorn_radius, _config.base_radius_px)
	assert_eq(first_radius, _config.base_radius_px)
	assert_almost_eq(
		spell.get_last_pulse().radius, _config.base_radius_px * 1.5, TOLERANCE, "zweiter Wurf"
	)
