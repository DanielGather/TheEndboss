extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 6): die drei Formen des Pulsschlags (Feuerwalze,
# Implosion, Zwillingspuls) mit ihren Vertiefungen (Rollende Glut, Schwerpunkt, Dreiklang) und
# Meisterkarten (Lawine, Schwarzes Loch, Vielklang) im Dungeon. Die erwarteten Werte kommen aus den
# Feldern der Effekte und der echten Config des Pulsschlags, nicht aus dem Code des Zaubers.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
## Angriffsschaden und Basiswert: der Schaden in der Mitte ist `base_damage_factor` mal 10.
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001
const MAX_FRAMES: int = 200
const FRAME_MS: float = 16.0

var _config: PulseConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## Schaden in der Mitte ohne Talente (kein Krit: Krit-Chance 0).
func _center_damage() -> float:
	return ATTACK_DAMAGE * _config.base_damage_factor


## Ein Gegner ohne eigenen Trefferkreis an `position`.
func _enemy(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 0.0)


func _ids(hits: Array[AbilityHit]) -> Array[String]:
	var ids: Array[String] = []
	for hit in hits:
		ids.append(hit.target_id)
	return ids


func _roller() -> FireRollerEffect:
	var roller := FireRollerEffect.new()
	roller.reach_percent = 60.0
	return roller


func _implosion() -> ImplosionEffect:
	var implosion := ImplosionEffect.new()
	implosion.pull_px = 50.0
	implosion.center_radius_percent = 40.0
	implosion.center_damage_percent = 50.0
	implosion.center_delay_ms = 150.0
	return implosion


func _twin() -> TwinPulseEffect:
	var twin := TwinPulseEffect.new()
	twin.pulse_count = 2
	twin.delay_ms = 250.0
	twin.damage_percent = 60.0
	return twin


## Ein Zauber, dessen Figur zuletzt in Richtung `direction` gelaufen ist (jetzt bei 0, 0).
func _walking(direction: Vector2) -> PulseStartSpell:
	var spell := PulseStartSpell.create(_config, 0)
	spell.note_figure_position(-direction * 10.0)
	spell.note_figure_position(Vector2.ZERO)
	return spell


## Alle wartenden Pulse eines Wurfs, Bild für Bild (mit Obergrenze).
func _advance_all(spell: PulseStartSpell, enemies: Array[TargetCandidate]) -> Array[AreaPulse]:
	var fired: Array[AreaPulse] = []
	for _frame in MAX_FRAMES:
		fired.append_array(spell.advance_pulses(FRAME_MS, enemies))
	return fired


## Feuerwalze (Rang 4): ein Halbkreis in Laufrichtung mit mehr Reichweite; hinter der Figur trifft
## sie nicht, auch nicht im alten Radius.
func test_the_fire_roller_reaches_further_but_only_in_front() -> void:
	var roller := _roller()
	var reach := _config.base_radius_px * (1.0 + roller.reach_percent / 100.0)
	var enemies: Array[TargetCandidate] = [
		_enemy("front", Vector2(reach - 5.0, 0.0)),
		_enemy("behind", Vector2(-_config.base_radius_px / 2.0, 0.0)),
		_enemy("side", Vector2(0.0, reach - 5.0)),
	]

	var hits := _walking(Vector2.RIGHT).strike(
		_stats([roller] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", enemies, _rng()
	)

	assert_eq(_ids(hits), ["front", "side"] as Array[String])
	assert_almost_eq(
		_walking(Vector2.RIGHT).get_radius(_stats([] as Array[AbilityUpgradeEffect])),
		_config.base_radius_px,
		TOLERANCE
	)


## Die Walze zeigt in die letzte Laufrichtung, auch wenn die Figur stehen bleibt; das Planen nutzt
## denselben Halbkreis (sonst liefe die Abklingzeit für leere Würfe ab).
func test_the_fire_roller_keeps_the_last_direction_and_plans_with_it() -> void:
	var stats := _stats([_roller()] as Array[AbilityUpgradeEffect])
	var spell := _walking(Vector2.LEFT)
	spell.note_figure_position(Vector2.ZERO)
	var behind: Array[TargetCandidate] = [_enemy("right", Vector2(50.0, 0.0))]
	var ahead: Array[TargetCandidate] = [_enemy("left", Vector2(-50.0, 0.0))]

	var planned_behind := false
	for _frame in MAX_FRAMES:
		if (
			spell.plan_cast(
				FRAME_MS, Vector2.ZERO, behind, stats, DungeonConfig.NoTargetCooldown.PAUSE
			)
			!= null
		):
			planned_behind = true
	var planned_ahead := false
	for _frame in MAX_FRAMES:
		if (
			spell.plan_cast(
				FRAME_MS, Vector2.ZERO, ahead, stats, DungeonConfig.NoTargetCooldown.PAUSE
			)
			!= null
		):
			planned_ahead = true
			break

	assert_false(planned_behind, "hinter der Figur wirkt die Walze nicht")
	assert_true(planned_ahead)
	assert_eq(_ids(spell.strike(stats, Vector2.ZERO, "", ahead, _rng())), ["left"] as Array[String])


## Rollende Glut (Rang 5, nur mit Feuerwalze): Die Walze lässt brennenden Boden vor der Figur
## liegen, je Sekunde mit dem Anteil des Treffers.
func test_rolling_ember_leaves_burning_ground_in_front() -> void:
	var roller := _roller()
	var ember := RollingEmberEffect.new()
	ember.radius_percent = 50.0
	ember.puddle = FirePuddleParams.new()
	ember.puddle.duration_ms = 2000.0
	ember.puddle.tick_ms = 500.0
	ember.puddle.damage_percent = 10.0
	var reach := _config.base_radius_px * (1.0 + roller.reach_percent / 100.0)
	var spell := _walking(Vector2.RIGHT)
	var stats := _stats([roller, ember] as Array[AbilityUpgradeEffect])
	spell.strike(
		stats,
		Vector2.ZERO,
		"",
		[_enemy("front", Vector2(20.0, 0.0))] as Array[TargetCandidate],
		_rng()
	)

	var ground := spell.get_ground()
	assert_eq(ground.size(), 1)
	assert_almost_eq(ground[0].radius_px, reach * ember.radius_percent / 100.0, TOLERANCE)
	assert_almost_eq(ground[0].position.x, reach / 2.0, TOLERANCE)
	assert_almost_eq(ground[0].duration_ms, ember.puddle.duration_ms, TOLERANCE)
	var ticks: Array[AbilityHit] = []
	var on_ground: Array[TargetCandidate] = [_enemy("on", Vector2(reach / 2.0, 0.0))]
	for _frame in 63:
		ticks.append_array(spell.advance_ground(FRAME_MS, on_ground))
	var per_second := 0.0
	for tick in ticks:
		per_second += tick.amount
	assert_almost_eq(
		per_second,
		_center_damage() * ember.puddle.damage_percent / 100.0 * 1000.0 / ember.puddle.tick_ms,
		TOLERANCE
	)


## Lawine (Meisterkarte nach Feuerwalze): Die Walze geht doppelt so weit; Stufe 2 stößt jeden
## Getroffenen bis an ihr Ende.
func test_the_avalanche_doubles_the_reach_and_pushes_to_the_end() -> void:
	var roller := _roller()
	var avalanche := AvalancheEffect.new()
	avalanche.reach_factor = 2.0
	var stage_two := AvalancheEffect.new()
	stage_two.reach_factor = 2.0
	stage_two.pushes_to_end = true
	var reach := (
		_config.base_radius_px * (1.0 + roller.reach_percent / 100.0) * avalanche.reach_factor
	)
	var enemies: Array[TargetCandidate] = [
		_enemy("far", Vector2(reach - 5.0, 0.0)), _enemy("near", Vector2(40.0, 0.0))
	]

	var stage_one_hits := _walking(Vector2.RIGHT).strike(
		_stats([roller, avalanche] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)
	var stage_two_hits := _walking(Vector2.RIGHT).strike(
		_stats([roller, avalanche, stage_two] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)

	assert_eq(_ids(stage_one_hits), ["far", "near"] as Array[String])
	assert_eq(stage_one_hits[1].push, Vector2.ZERO)
	assert_almost_eq(stage_two_hits[1].push.x, reach - 40.0, TOLERANCE)
	assert_almost_eq(stage_two_hits[0].push.x, 5.0, TOLERANCE)


## Implosion (Rang 4): zieht jeden Getroffenen zur Mitte (höchstens bis dorthin); nach der
## Verzögerung trifft ein Mittelschlag alle, die dann nahe der Mitte stehen, mit dem Anteil.
func test_the_implosion_pulls_in_and_strikes_the_center_later() -> void:
	var implosion := _implosion()
	var spell := PulseStartSpell.create(_config, 0)
	var stats := _stats([implosion] as Array[AbilityUpgradeEffect])
	var hits := spell.strike(
		stats,
		Vector2.ZERO,
		"",
		(
			[_enemy("far", Vector2(100.0, 0.0)), _enemy("close", Vector2(20.0, 0.0))]
			as Array[TargetCandidate]
		),
		_rng()
	)

	assert_almost_eq(hits[0].push.x, -implosion.pull_px, TOLERANCE)
	assert_almost_eq(hits[1].push.x, -20.0, TOLERANCE, "höchstens bis zur Mitte")
	var center_radius := _config.base_radius_px * implosion.center_radius_percent / 100.0
	var after_pull: Array[TargetCandidate] = [
		_enemy("far", Vector2(center_radius + 10.0, 0.0)), _enemy("close", Vector2.ZERO)
	]
	assert_true(spell.advance_pulses(implosion.center_delay_ms - 1.0, after_pull).is_empty())
	var fired := spell.advance_pulses(1.0, after_pull)
	assert_eq(fired.size(), 1)
	assert_eq(_ids(fired[0].hits), ["close"] as Array[String])
	assert_almost_eq(
		fired[0].hits[0].amount,
		_center_damage() * implosion.center_damage_percent / 100.0,
		TOLERANCE
	)
	assert_almost_eq(fired[0].radius, center_radius, TOLERANCE)
	assert_eq(fired[0].hits[0].source_ability_id, AbilityHit.SOURCE_PULSE)
	assert_eq(fired[0].hits[0].element, Element.Kind.FIRE)


## Mit Strudel gilt der stärkere Zug (keine Summe, Etappe 0).
func test_the_implosion_and_the_whirl_take_the_stronger_pull() -> void:
	var implosion := _implosion()
	var stats := _stats([implosion] as Array[AbilityUpgradeEffect])
	stats.area_shape = AreaShape.new()
	stats.area_shape.pull_px = 30.0
	var stronger := _stats([implosion] as Array[AbilityUpgradeEffect])
	stronger.area_shape = AreaShape.new()
	stronger.area_shape.pull_px = 90.0
	var enemies: Array[TargetCandidate] = [_enemy("far", Vector2(120.0, 0.0))]

	var weak_whirl := PulseStartSpell.create(_config, 0).strike(
		stats, Vector2.ZERO, "", enemies, _rng()
	)
	var strong_whirl := PulseStartSpell.create(_config, 0).strike(
		stronger, Vector2.ZERO, "", enemies, _rng()
	)

	assert_almost_eq(weak_whirl[0].push.x, -implosion.pull_px, TOLERANCE)
	assert_almost_eq(strong_whirl[0].push.x, -90.0, TOLERANCE)


## Schwerpunkt (Rang 5, nur mit Implosion): Der Mittelschlag hat mehr Krit-Chance (hier 100
## Punkte, damit der Wurf sicher ist); der Puls selbst nicht.
func test_the_center_of_gravity_raises_the_crit_chance_of_the_center_strike() -> void:
	var gravity := CenterCritEffect.new()
	gravity.crit_points = 100.0
	var enemies: Array[TargetCandidate] = [_enemy("mid", Vector2.ZERO)]
	var spell := PulseStartSpell.create(_config, 0)
	var plain := PulseStartSpell.create(_config, 0)

	var pulse_hits := spell.strike(
		_stats([_implosion(), gravity] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)
	plain.strike(
		_stats([_implosion()] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", enemies, _rng()
	)

	assert_false(pulse_hits[0].is_crit)
	assert_true(_advance_all(spell, enemies)[0].hits[0].is_crit)
	assert_false(_advance_all(plain, enemies)[0].hits[0].is_crit)


## Schwarzes Loch (Meisterkarte nach Implosion): Der Mittelschlag hält fest; Stufe 2 länger, und
## jeder Treffer des Pulses macht an Festgehaltenen mehr.
func test_the_black_hole_holds_the_center_and_hurts_the_held_more() -> void:
	var hole := BlackHoleEffect.new()
	hole.hold_ms = 500.0
	var stage_two := BlackHoleEffect.new()
	stage_two.hold_ms = 1000.0
	stage_two.held_damage_bonus_percent = 25.0
	var enemies: Array[TargetCandidate] = [_enemy("mid", Vector2.ZERO)]
	var spell := PulseStartSpell.create(_config, 0)

	var pulse_hits := spell.strike(
		_stats([_implosion(), hole, stage_two] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)
	var center_hit := _advance_all(spell, enemies)[0].hits[0]

	assert_eq(pulse_hits[0].hold_ms, 0.0, "der Puls hält nicht, nur der Mittelschlag")
	assert_eq(center_hit.hold_ms, stage_two.hold_ms)
	assert_eq(pulse_hits[0].held_damage_bonus_percent, stage_two.held_damage_bonus_percent)
	var marks := EnemyTalentMarks.new()
	marks.on_pulse_hit(center_hit)
	assert_true(marks.is_held())
	assert_almost_eq(
		marks.get_held_factor(pulse_hits[0].held_damage_bonus_percent), 1.25, TOLERANCE
	)
	marks.advance(stage_two.hold_ms)
	assert_false(marks.is_held())
	assert_eq(marks.get_held_factor(pulse_hits[0].held_damage_bonus_percent), 1.0)


## Zwillingspuls (Rang 4): zwei Pulse im Abstand, je mit dem Anteil des Schadens; der zweite um die
## Figur, wo sie dann steht.
func test_the_twin_pulse_strikes_twice_with_its_share() -> void:
	var twin := _twin()
	var spell := PulseStartSpell.create(_config, 0)
	spell.note_figure_position(Vector2.ZERO)
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(30.0, 0.0))]

	var first := spell.strike(
		_stats([twin] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", enemies, _rng()
	)
	spell.note_figure_position(Vector2(30.0, 0.0))

	var share := _center_damage() * twin.damage_percent / 100.0
	assert_almost_eq(
		first[0].amount,
		(
			PulseWave.get_damage_factor(30.0, _config.base_radius_px, _config.edge_damage_percent)
			* share
		),
		TOLERANCE
	)
	assert_true(spell.advance_pulses(twin.delay_ms - 1.0, enemies).is_empty())
	var second := spell.advance_pulses(1.0, enemies)
	assert_eq(second.size(), 1)
	assert_eq(second[0].center, Vector2(30.0, 0.0))
	assert_almost_eq(second[0].hits[0].amount, share, TOLERANCE)
	assert_eq(second[0].hits[0].source_ability_id, AbilityHit.SOURCE_PULSE)
	assert_true(spell.advance_pulses(twin.delay_ms * 4.0, enemies).is_empty())


## Dreiklang (Rang 5, nur mit Zwillingspuls): jeder vierte Wurf mit einem dritten Puls.
func test_the_triad_adds_a_third_pulse_every_fourth_cast() -> void:
	var triad := TriadEffect.new()
	triad.every = 4
	var stats := _stats([_twin(), triad] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2.ZERO)]

	var followers: Array[int] = []
	for _cast in 4:
		spell.strike(stats, Vector2.ZERO, "", enemies, _rng())
		followers.append(_advance_all(spell, enemies).size())

	assert_eq(followers, [1, 1, 1, 2] as Array[int])


## Vielklang (Meisterkarte nach Zwillingspuls): Jeder Puls ist um den Anteil größer als der davor,
## auf Stufe 2 auch stärker.
func test_the_polyphony_makes_each_pulse_bigger_than_the_last() -> void:
	var swell := SwellEffect.new()
	swell.radius_step_percent = 25.0
	var stage_two := SwellEffect.new()
	stage_two.radius_step_percent = 25.0
	stage_two.damage_step_percent = 15.0
	var twin := _twin()
	var spell := PulseStartSpell.create(_config, 0)
	spell.note_figure_position(Vector2.ZERO)
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2.ZERO)]

	spell.strike(
		_stats([twin, swell, stage_two] as Array[AbilityUpgradeEffect]),
		Vector2.ZERO,
		"",
		enemies,
		_rng()
	)
	var second := _advance_all(spell, enemies)[0]

	assert_almost_eq(second.radius, _config.base_radius_px * 1.25, TOLERANCE)
	assert_almost_eq(
		second.hits[0].amount, _center_damage() * twin.damage_percent / 100.0 * 1.15, TOLERANCE
	)


## Der Dornenschlag nimmt keine Form an: ein voller Kreis, kein zweiter Puls, kein Mittelschlag.
func test_the_thorn_pulse_takes_no_form() -> void:
	var thorns := ThornPulseEffect.new()
	var enemies: Array[TargetCandidate] = [_enemy("behind", Vector2(-50.0, 0.0))]
	var roller_spell := _walking(Vector2.RIGHT)
	var twin_spell := PulseStartSpell.create(_config, 0)
	var implosion_spell := PulseStartSpell.create(_config, 0)

	var roller_hits := roller_spell.strike_thorns(
		_stats([_roller(), thorns] as Array[AbilityUpgradeEffect]), Vector2.ZERO, enemies, _rng()
	)
	twin_spell.strike_thorns(
		_stats([_twin(), thorns] as Array[AbilityUpgradeEffect]), Vector2.ZERO, enemies, _rng()
	)
	implosion_spell.strike_thorns(
		_stats([_implosion(), thorns] as Array[AbilityUpgradeEffect]), Vector2.ZERO, enemies, _rng()
	)

	assert_eq(_ids(roller_hits), ["behind"] as Array[String])
	assert_true(_advance_all(twin_spell, enemies).is_empty())
	assert_true(_advance_all(implosion_spell, enemies).is_empty())
