extends GutTest

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): die Runenminen-Talente der Ränge 1 bis 3, 6 und 8
# (Schwarzpulver, Stolperdraht; Hohlladung, Minenwurf, Lockrune; Nachbeben, Nachschub, Fesselrune;
# Fernzünder, Minenläufer, Dichtes Feld; Letzte Reserve, Eingegraben). Die erwarteten Werte kommen
# aus den Feldern der Effekte (Startwerte des PRD) und der echten Config der Runenmine.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const ATTACK_DAMAGE: float = 10.0
const ENEMY_RADIUS: float = 10.0
const TOLERANCE: float = 0.0001

var _config: RuneMineConfig
var _spell: RuneMineStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func before_each() -> void:
	_spell = RuneMineStartSpell.create(_config, 0)
	_spell.is_main = true
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


## Die Werte der Runenmine mit diesen Talenten; Krit-Chance 0 (Treffer ohne Zufall).
func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)
	return AbilityStats.compute(
		_config, character, [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, at: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, at, ENEMY_RADIUS)


func _full() -> float:
	return ATTACK_DAMAGE * _config.base_damage_factor


func _lay(
	at: Vector2, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	return _spell.strike(stats, at, "", enemies, _rng)


func _hit_on(hits: Array[AbilityHit], target_id: String) -> AbilityHit:
	for hit in hits:
		if hit.target_id == target_id and hit.amount > 0.0:
			return hit
	return null


## Schwarzpulver: +10 % Schaden je Explosion.
func test_black_powder_raises_the_damage_of_an_explosion() -> void:
	var powder := DamageBonusEffect.new()
	powder.percent = 10.0
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(20, 0))]
	_lay(Vector2.ZERO, enemies, _stats([powder] as Array[AbilityUpgradeEffect]))

	var hits := _spell.advance_ground(_config.arm_ms, enemies)

	assert_almost_eq(_hit_on(hits, "a").amount, _full() * 1.1, TOLERANCE)


## Stolperdraht: Der Kontaktkreis ist 50 % größer (22 → 33); ein Gegner knapp außerhalb des alten
## zündet die Mine.
func test_tripwire_makes_the_contact_circle_larger() -> void:
	var tripwire := MineTriggerRadiusEffect.new()
	var at := _config.trigger_radius_px * (1.0 + tripwire.percent / 200.0) + ENEMY_RADIUS
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(at, 0))]
	_lay(Vector2.ZERO, enemies, _stats([] as Array[AbilityUpgradeEffect]))
	assert_true(_spell.advance_ground(_config.arm_ms, enemies).is_empty(), "ohne Talent nicht")

	before_each()
	_lay(Vector2.ZERO, enemies, _stats([tripwire] as Array[AbilityUpgradeEffect]))

	assert_not_null(_hit_on(_spell.advance_ground(_config.arm_ms, enemies), "a"))


## Hohlladung: Wer die Mine berührt, nimmt doppelten Schaden; der Nachbar im Umkreis nicht. Zündet
## sie über die Höchstzahl, gibt es keinen Berührer.
func test_shaped_charge_doubles_the_damage_on_the_toucher_only() -> void:
	var charge := ShapedChargeEffect.new()
	var stats := _stats([charge] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(80, 0)), _enemy("toucher", Vector2(20, 0))
	]
	_lay(Vector2.ZERO, enemies, stats)

	var hits := _spell.advance_ground(_config.arm_ms, enemies)

	assert_almost_eq(
		_hit_on(hits, "toucher").amount, _full() * charge.damage_percent / 100.0, TOLERANCE
	)
	assert_almost_eq(_hit_on(hits, "near").amount, _full(), TOLERANCE)
	before_each()
	var bystander: Array[TargetCandidate] = [_enemy("b", Vector2(0, 60))]
	_lay(Vector2.ZERO, bystander, stats)
	for index in _config.max_mines:
		hits = _lay(Vector2(1000.0 + 300.0 * index, 0.0), bystander, stats)
	assert_almost_eq(_hit_on(hits, "b").amount, _full(), TOLERANCE, "Höchstzahl: kein Berührer")


## Minenwurf: Die Mine landet bis 120 px zum nächsten Gegner hin, ein näherer liegt sie unter ihm.
func test_mine_throw_lands_toward_the_nearest_enemy() -> void:
	var throw := MineThrowEffect.new()
	var stats := _stats([throw] as Array[AbilityUpgradeEffect])
	_lay(Vector2.ZERO, [_enemy("far", Vector2(300, 0))] as Array[TargetCandidate], stats)
	_lay(Vector2.ZERO, [_enemy("close", Vector2(0, 50))] as Array[TargetCandidate], stats)

	assert_eq(_spell.get_mines()[0].position, Vector2(throw.range_px, 0))
	assert_eq(_spell.get_mines()[1].position, Vector2(0, 50))


## Lockrune: Ein Gegner im Umkreis 140 um eine scharfe Mine bekommt ein Laufziel (ein Treffer ohne
## Schaden und Element, der für nichts zählt); weiter weg oder vor dem Scharfwerden nicht.
func test_lure_rune_gives_enemies_near_an_armed_mine_a_goal() -> void:
	var lure := LureRuneEffect.new()
	var stats := _stats([lure] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(lure.radius_px - 5.0, 0)), _enemy("far", Vector2(0, 200))
	]
	_lay(Vector2.ZERO, enemies, stats)
	assert_true(
		_spell.advance_ground(_config.arm_ms - 1.0, enemies).is_empty(), "noch nicht scharf"
	)

	var hits := _spell.advance_ground(1.0, enemies)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "near")
	assert_eq(hits[0].amount, 0.0)
	assert_eq(hits[0].lure_to, Vector2.ZERO)
	assert_eq(hits[0].lure_ms, lure.memory_ms)
	assert_true(hits[0].is_minor_tick)
	assert_eq(hits[0].element, Element.Kind.NONE)


## Lockrune am Gegner: Ein gelockter Fernkämpfer läuft auf die Mine zu, statt Abstand zur Figur zu
## halten, und erreicht sie; ohne neue Lockung folgt er ihr nicht mehr. (Lockrune und Strudel
## zusammen: test_dungeon_hit_applier_rune_mine.gd.)
func test_a_lured_ranged_enemy_walks_onto_the_mine() -> void:
	var lure := LureRuneEffect.new()
	var marks_hit := AbilityHit.create("2", 0.0)
	marks_hit.lure_to = Vector2(600, 0)
	marks_hit.lure_ms = lure.memory_ms
	var archer := RangedDungeonEnemy.create(2, EnemyFixture.build_ranged(), Vector2(500, 0), 0.0)
	var player := Vector2(1000, 0)

	var frames := 0
	while archer.position.distance_to(marks_hit.lure_to) > 1.0 and frames < 100:
		archer.marks.on_pulse_hit(marks_hit)
		archer.advance_conditions(16.0)
		archer.move(16.0, player, Vector2(3000, 1688), 15.0)
		frames += 1

	assert_lt(frames, 100, "er erreicht die Mine")
	assert_true(archer.marks.is_lured())
	archer.advance_conditions(lure.memory_ms)
	assert_false(archer.marks.is_lured(), "ohne neue Lockung folgt er der Mine nicht mehr")


## Nachbeben: 0,5 s nach der Explosion bebt der 1,5-fache Umkreis mit 40 % (voller Treffer); ein
## Gegner außerhalb der Explosion nimmt nur das Beben.
func test_aftershock_hits_the_larger_circle_later() -> void:
	var quake := AftershockEffect.new()
	var outside := _config.explosion_radius_px * 1.3
	var enemies: Array[TargetCandidate] = [
		_enemy("toucher", Vector2(20, 0)), _enemy("outside", Vector2(outside, 0))
	]
	_lay(Vector2.ZERO, enemies, _stats([quake] as Array[AbilityUpgradeEffect]))
	var first := _spell.advance_ground(_config.arm_ms, enemies)
	assert_null(_hit_on(first, "outside"))
	assert_true(_spell.advance_ground(quake.delay_ms - 1.0, enemies).is_empty())

	var hits := _spell.advance_ground(1.0, enemies)

	var expected := _full() * quake.damage_percent / 100.0
	assert_almost_eq(_hit_on(hits, "outside").amount, expected, TOLERANCE)
	assert_almost_eq(_hit_on(hits, "toucher").amount, expected, TOLERANCE)
	assert_false(_hit_on(hits, "outside").is_minor_tick, "ein voller Treffer")
	assert_eq(_hit_on(hits, "outside").element, Element.Kind.FIRE)


## Nachschub: Zündet eine Mine durch Berührung, ist die Abklingzeit um; höchstens einmal je Sekunde
## und nur am Hauptzauber.
func test_resupply_ends_the_cooldown_once_a_second() -> void:
	var resupply := ResupplyEffect.new()
	var stats := _stats([resupply] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(20, 0))]
	_spell.plan_cast(16.0, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE)
	_lay(Vector2.ZERO, enemies, stats)
	_lay(Vector2(0, 5), enemies, stats)
	assert_gt(_spell.get_cooldown().get_remaining_ms(), 0.0)

	_spell.advance_ground(_config.arm_ms, enemies)
	assert_true(_spell.get_cooldown().is_ready(), "die erste Berührung")

	_spell.plan_cast(16.0, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE)
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(_config.arm_ms, enemies)
	assert_false(_spell.get_cooldown().is_ready(), "innerhalb der Sperrzeit nicht")
	before_each()
	_spell.is_main = false
	_spell.plan_cast(16.0, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE)
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(_config.arm_ms, enemies)
	assert_false(_spell.get_cooldown().is_ready(), "nicht am Zweitzauber")


## Fesselrune: Die Treffer der Explosion halten 1 s fest, Elite 0,5 s.
func test_binding_rune_holds_survivors_and_elites_shorter() -> void:
	var binding := BindingRuneEffect.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(20, 0))]
	_lay(Vector2.ZERO, enemies, _stats([binding] as Array[AbilityUpgradeEffect]))
	var hit := _hit_on(_spell.advance_ground(_config.arm_ms, enemies), "a")
	var normal := EnemyTalentMarks.new()
	var elite := EnemyTalentMarks.new()

	normal.on_pulse_hit(hit, false)
	elite.on_pulse_hit(hit, true)

	assert_eq(normal.hold_remaining_ms, binding.hold_ms)
	assert_eq(elite.hold_remaining_ms, binding.elite_hold_ms)


## Fernzünder: Nach 3 s unberührt zündet eine scharfe Mine, sobald ein Gegner im doppelten Umkreis
## ist, und trifft ihn (der Umkreis der Explosion verdoppelt sich).
func test_remote_detonator_fires_at_an_enemy_in_twice_the_radius() -> void:
	var remote := RemoteDetonatorEffect.new()
	var at := _config.explosion_radius_px * 1.5
	var enemies: Array[TargetCandidate] = [_enemy("far", Vector2(at, 0))]
	_lay(Vector2.ZERO, enemies, _stats([remote] as Array[AbilityUpgradeEffect]))
	assert_true(
		_spell.advance_ground(_config.arm_ms + remote.idle_ms - 1.0, enemies).is_empty(),
		"vorher nicht"
	)

	var hits := _spell.advance_ground(1.0, enemies)

	assert_almost_eq(_hit_on(hits, "far").amount, _full(), TOLERANCE)
	assert_true(_spell.get_mines().is_empty())


## Minenläufer: Steht die Figur auf einer eigenen scharfen Mine, ist sie 1,5 s lang 25 % schneller;
## nur am Hauptzauber.
func test_mine_runner_speeds_up_the_figure_on_an_armed_mine() -> void:
	var runner := MineRunnerEffect.new()
	var stats := _stats([runner] as Array[AbilityUpgradeEffect])
	var none: Array[TargetCandidate] = []
	_lay(Vector2.ZERO, none, stats)
	_spell.note_figure_position(Vector2(5, 0))
	_spell.advance_ground(_config.arm_ms - 1.0, none)
	assert_eq(_spell.get_move_speed_factor(), 1.0, "noch nicht scharf")

	_spell.advance_ground(1.0, none)
	assert_almost_eq(_spell.get_move_speed_factor(), 1.0 + runner.speed_percent / 100.0, TOLERANCE)
	_spell.note_figure_position(Vector2(500, 0))
	_spell.advance_ground(runner.duration_ms, none)
	assert_eq(_spell.get_move_speed_factor(), 1.0, "nach 1,5 s vorbei")


## Dichtes Feld: Am Hauptzauber liegen 8 statt 6 Minen, bevor die älteste zündet; am Zweitzauber 6.
func test_dense_field_lets_more_mines_lie_on_the_main_spell_only() -> void:
	var dense := DenseFieldEffect.new()
	var stats := _stats([dense] as Array[AbilityUpgradeEffect])
	var none: Array[TargetCandidate] = []
	for index in _config.max_mines + dense.extra_mines + 1:
		_lay(Vector2(300.0 * index, 0.0), none, stats)
	assert_eq(_spell.get_mines().size(), _config.max_mines + dense.extra_mines)
	before_each()
	_spell.is_main = false
	for index in _config.max_mines + dense.extra_mines:
		_lay(Vector2(300.0 * index, 0.0), none, stats)
	assert_eq(_spell.get_mines().size(), _config.max_mines)


## Letzte Reserve: Unter 35 % Leben ist eine neue Mine sofort scharf und macht 25 % mehr; darüber
## nicht.
func test_last_reserve_arms_at_once_and_hits_harder_below_the_threshold() -> void:
	var reserve := LastReserveEffect.new()
	var stats := _stats([reserve] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(20, 0))]
	_spell.adapt(stats, 0.5)
	_lay(Vector2.ZERO, enemies, stats)
	assert_true(_spell.advance_ground(1.0, enemies).is_empty(), "über der Schwelle nicht scharf")
	before_each()
	_spell.adapt(stats, reserve.life_percent / 100.0 - 0.01)
	_lay(Vector2.ZERO, enemies, stats)

	var hits := _spell.advance_ground(1.0, enemies)

	var expected := _full() * (1.0 + reserve.damage_percent / 100.0)
	assert_almost_eq(_hit_on(hits, "a").amount, expected, TOLERANCE)


## Eingegraben: Nach 0,5 s Stand legt der Hauptzauber 30 % schneller; ein Schritt beendet es.
func test_dug_in_lays_faster_after_standing_still() -> void:
	var dug_in := DugInEffect.new()
	var stats := _stats([dug_in] as Array[AbilityUpgradeEffect])
	var none: Array[TargetCandidate] = []
	var keep := DungeonConfig.NoTargetCooldown.CONTINUE
	_spell.plan_cast(16.0, Vector2.ZERO, none, stats, keep)
	_spell.plan_cast(dug_in.standing_ms - 16.0, Vector2.ZERO, none, stats, keep)
	assert_eq(_spell.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms, "noch nicht lange genug")

	_spell.plan_cast(16.0, Vector2.ZERO, none, stats, keep)
	var expected := stats.cooldown_ms / (1.0 + dug_in.speed_percent / 100.0)
	assert_almost_eq(_spell.adapt(stats, 1.0).cooldown_ms, expected, TOLERANCE)

	_spell.plan_cast(16.0, Vector2(10, 0), none, stats, keep)
	assert_eq(_spell.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms, "ein Schritt beendet es")
	_spell.is_main = false
	_spell.plan_cast(dug_in.standing_ms, Vector2(10, 0), none, stats, keep)
	assert_eq(_spell.adapt(stats, 1.0).cooldown_ms, stats.cooldown_ms, "nicht am Zweitzauber")
