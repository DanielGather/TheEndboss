extends GutTest

# Neu (PRD Talentbäume der Zauber 7.3, Etappe 11): die Formen der Glutgeister (Geisterschwarm,
# Koloss, Irrlichter), ihre Vertiefungen (Übermacht, Stampfen, Zwielicht), die Ränge 6 und 8
# (Sammelgeister, Feuertaufe, Glutfährte; Geistersprung, Letztes Geleit) und die Meisterkarten
# (Funkenmeer, Titan, Lichterbrut). Die erwarteten Werte kommen aus den Feldern der Effekte und der
# echten Config der Glutgeister.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 100.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001

var _config: EmberSpiritsConfig
var _spell: EmberSpiritsStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig


func before_each() -> void:
	_spell = EmberSpiritsStartSpell.create(_config, 0)
	_spell.is_main = true
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


## Die Werte der Glutgeister mit diesen Talenten; `crit_chance` 0 (Treffer ohne Zufall).
func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)
	return AbilityStats.compute(
		_config, character, [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _lead(
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(_spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


## Bis zum nächsten Angriffstakt (höchstens `max_frames` Bilder): wie viele Bilder es brauchte.
func _frames_to_attack(
	enemies: Array[TargetCandidate], stats: EffectiveAbilityStats, max_frames: int = 40
) -> int:
	_spell.take_started_casts()
	for frame in max_frames:
		_spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng)
		if _spell.take_started_casts() > 0:
			return frame + 1
	return -1


func _death(id: String, at: Vector2) -> EnemyDeath:
	var death := EnemyDeath.create(at, null)
	death.enemy_id = id
	death.source_ability_id = AbilityHit.SOURCE_EMBER_SPIRITS
	return death


func _hits_on(hits: Array[AbilityHit], target_id: String) -> Array[AbilityHit]:
	var on_target: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == target_id:
			on_target.append(hit)
	return on_target


func _swarm() -> SpiritSwarmEffect:
	var swarm := SpiritSwarmEffect.new()
	swarm.damage_percent = 60.0
	swarm.lifetime_ms = 6000.0
	swarm.per_spirit = 1
	swarm.max_total = 12
	return swarm


func _colossus() -> ColossusEffect:
	var colossus := ColossusEffect.new()
	colossus.radius_px = 50.0
	return colossus


func _wisps() -> WispsEffect:
	var wisps := WispsEffect.new()
	wisps.orb_speed_px = 500.0
	wisps.orb_radius_px = 8.0
	wisps.range_percent = 25.0
	return wisps


## Geisterschwarm: jeder Geist 60 %; jeder Kill ruft einen Geist für 6 s, höchstens so viele wie die
## eigenen (2), und nur mit Kills.
func test_the_swarm_grows_with_kills_up_to_the_own_spirits() -> void:
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var stats := _stats([_swarm()] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(0, 90))
	]
	var hits := _lead(1, enemies, stats)
	assert_almost_eq(hits[0].amount, plain.damage_per_hit * 0.6, TOLERANCE)
	_lead(20, enemies, stats)
	assert_eq(_spell.get_pack().get_count(), 2, "ohne Kill kein Geist mehr")
	var foreign := _death("b", ORIGIN)
	foreign.source_ability_id = AbilityHit.SOURCE_FIREBALL
	_spell.note_deaths([_death("x", ORIGIN), foreign] as Array[EnemyDeath])
	_lead(1, enemies, stats)
	assert_eq(_spell.get_pack().get_count(), 2, "nur Kills der Geister an Getroffenen zählen")
	enemies.append(_enemy("c", Vector2(0, -95)))
	_lead(12, enemies, stats)
	_spell.note_deaths([_death("a", ORIGIN), _death("c", ORIGIN)] as Array[EnemyDeath])
	_lead(1, enemies, stats)
	assert_eq(_spell.get_pack().get_temporary_count(), 2)
	assert_eq(_spell.get_pack().get_count(), 4)
	_lead(11, enemies, stats)
	_spell.note_deaths([_death("b", ORIGIN)] as Array[EnemyDeath])
	_lead(1, enemies, stats)
	assert_eq(_spell.get_pack().get_temporary_count(), 2, "höchstens so viele wie die eigenen")
	_lead(61, [] as Array[TargetCandidate], stats)
	assert_eq(_spell.get_pack().get_temporary_count(), 0, "nach 6 s erloschen")


## Die Grenze des Schwarms: so viele wie die eigenen Geister, zusammen höchstens 12; mit Funkenmeer
## Stufe 2 dreimal so viele, zusammen höchstens 16.
func test_the_swarm_has_its_limits() -> void:
	var tally := AbilityEffectTally.from_effects([_swarm()] as Array[AbilityUpgradeEffect])
	assert_eq(tally.spirit_talents.get_swarm_limit(2), 2)
	assert_eq(tally.spirit_talents.get_swarm_limit(8), 4)
	var sea := SparkSeaEffect.new()
	sea.swarm_per_spirit = 3
	sea.swarm_max_total = 16
	var grown := AbilityEffectTally.from_effects([_swarm(), sea] as Array[AbilityUpgradeEffect])
	assert_eq(grown.spirit_talents.get_swarm_limit(2), 6)
	assert_eq(grown.spirit_talents.get_swarm_limit(8), 8)


## Koloss: ein einziger Geist mit dem Schaden aller (2 Geister: doppelt), sein Stoß trifft alle im
## Umkreis 50 um das Ziel; mit Stampfen im Umkreis 80 und 40 px von der Mitte weg.
func test_the_colossus_strikes_with_the_damage_of_all() -> void:
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(150, 0)),
		_enemy("close", Vector2(150, 45)),
		_enemy("off", Vector2(150, 75))
	]
	var hits := _lead(1, enemies, _stats([_colossus()] as Array[AbilityUpgradeEffect]))
	assert_eq(_spell.get_pack().get_count(), 1)
	assert_eq(hits.size(), 2)
	assert_almost_eq(_hits_on(hits, "target")[0].amount, plain.damage_per_hit * 2.0, TOLERANCE)
	assert_eq(_hits_on(hits, "off").size(), 0)
	before_each()
	var stomp := StompEffect.new()
	stomp.radius_px = 80.0
	stomp.push_px = 40.0
	var stomped := _lead(1, enemies, _stats([_colossus(), stomp] as Array[AbilityUpgradeEffect]))
	assert_eq(stomped.size(), 3)
	assert_almost_eq(
		_hits_on(stomped, "off")[0].push, Vector2(0, 40), Vector2(TOLERANCE, TOLERANCE)
	)


## Irrlichter: Umkreis 400 statt 320; je Takt eine Kugel (Tempo 500), die erst beim Treffen Schaden
## macht. Ohne Erbe trifft sie nur ihr Ziel, mit Erbe (Durchbohren) auch den nächsten am Ziel.
func test_wisps_shoot_orbs_that_hit_later() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("far", Vector2(380, 0)), _enemy("next", Vector2(380, 30))
	]
	var stats := _stats([_wisps()] as Array[AbilityUpgradeEffect])
	assert_true(_lead(1, enemies, stats).is_empty(), "die Kugeln fliegen erst")
	var hits := _lead(8, enemies, stats)
	assert_eq(hits.size(), 2, "zwei Kugeln, je ein Treffer")
	assert_almost_eq(hits[0].amount, stats.damage_per_hit, TOLERANCE)
	before_each()
	var inherited := _stats([_wisps()] as Array[AbilityUpgradeEffect])
	inherited.companion_shape.strike_pierce = 1
	var pierced := _lead(9, enemies, inherited)
	assert_eq(pierced.size(), 4, "mit Erbe trifft jede Kugel einen weiteren")


## Zwielicht: Tötet eine Kugel ihr Ziel, fliegt sie zum nächsten Gegner weiter und trifft mit 60 %.
func test_twilight_sends_the_orb_on_after_a_kill() -> void:
	var twilight := TwilightEffect.new()
	twilight.damage_percent = 60.0
	var stats := _stats([_wisps(), twilight] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var first := _lead(4, enemies, stats)
	assert_eq(first.size(), 2)
	_spell.note_deaths([_death("a", ORIGIN + Vector2(100, 0))] as Array[EnemyDeath])
	var hits := _lead(4, [_enemy("b", Vector2(100, 100))] as Array[TargetCandidate], stats)
	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].amount, stats.damage_per_hit * 0.6, TOLERANCE)


## Übermacht: je Geist davor am selben Ziel in diesem Takt +15 %, höchstens +60 %.
func test_overpower_grows_with_the_strikes_before() -> void:
	var overpower := OverpowerEffect.new()
	overpower.percent_per_hit = 15.0
	overpower.max_percent = 60.0
	var stats := _stats([overpower] as Array[AbilityUpgradeEffect])
	stats.companion_shape.extra_spirits = 4
	var hits := _lead(1, [_enemy("a", Vector2(100, 0))] as Array[TargetCandidate], stats)
	var expected: Array[float] = [1.0, 1.15, 1.3, 1.45, 1.6, 1.6]
	assert_eq(hits.size(), expected.size())
	for index in hits.size():
		assert_almost_eq(hits[index].amount, stats.damage_per_hit * expected[index], TOLERANCE)


## Feuertaufe: Der erste Stoß jedes neuen Geists macht 200 %, der nächste wieder 100 %.
func test_baptism_of_fire_doubles_the_first_strike() -> void:
	var baptism := BaptismOfFireEffect.new()
	baptism.damage_percent = 200.0
	var stats := _stats([baptism] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var first := _lead(1, enemies, stats)
	var second := _lead(12, enemies, stats)
	assert_almost_eq(first[0].amount, stats.damage_per_hit * 2.0, TOLERANCE)
	assert_almost_eq(first[1].amount, stats.damage_per_hit * 2.0, TOLERANCE)
	assert_almost_eq(second[-1].amount, stats.damage_per_hit, TOLERANCE)


## Glutfährte: Gegner auf der Linie zum Ziel (Breite 30) nehmen 30 % als Nebentakt ohne Krit,
## höchstens 4 je Sturz.
func test_ember_trail_burns_the_enemies_on_the_dive() -> void:
	var trail := EmberTrailEffect.new()
	trail.width_px = 30.0
	trail.damage_percent = 30.0
	trail.max_targets = 4
	var stats := _stats([trail] as Array[AbilityUpgradeEffect])
	# Das Ziel ist der nächste Gegner; große Gegner dahinter reichen mit ihrem Kreis an die Linie.
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(200, 0))]
	for index in 6:
		enemies.append(
			TargetCandidate.create("big_%d" % index, ORIGIN + Vector2(20 + 30 * index, 200), 195.0)
		)
	var hits := _lead(1, enemies, stats)
	var first_dive := hits.slice(0, hits.find(_hits_on(hits, "target")[0]))
	assert_eq(first_dive.size(), 4, "höchstens 4 je Sturz")
	for hit: AbilityHit in first_dive:
		assert_true(hit.is_minor_tick)
		assert_false(hit.is_crit)
		assert_almost_eq(hit.amount, stats.damage_per_hit * 0.3, TOLERANCE)


## Sammelgeister: Am Ort eines Stoßes ziehen EP-Kugeln im Umkreis 80 zur Figur, eine Weile lang.
func test_collector_spirits_pull_orbs_near_their_strikes() -> void:
	var collector := CollectorSpiritsEffect.new()
	collector.radius_px = 80.0
	collector.hold_ms = 600.0
	_lead(
		1,
		[_enemy("a", Vector2(200, 0))] as Array[TargetCandidate],
		_stats([collector] as Array[AbilityUpgradeEffect])
	)
	assert_eq(_spell.get_collect_points().size(), 2)
	var orbs := ExpOrbField.new()
	var loot_config := ExpOrbLootConfig.new()
	loot_config.motion = LootMotionConfig.new()
	orbs.spawn(ORIGIN + Vector2(240, 0), 5, loot_config, _rng)
	orbs.spawn(ORIGIN + Vector2(500, 0), 5, loot_config, _rng)
	orbs.pull_near(_spell.get_collect_points(), _spell.get_collect_radius())
	assert_eq(orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(orbs.get_orbs()[1].pickup.state, LootPickup.State.POP)
	_lead(6, [] as Array[TargetCandidate], _stats([collector] as Array[AbilityUpgradeEffect]))
	assert_true(_spell.get_collect_points().is_empty(), "nach 0,6 s vorbei")


## Geistersprung: Nach einem Blink kommt der Takt sofort (nur am Hauptzauber).
func test_spirit_leap_attacks_right_after_a_blink() -> void:
	var leap := SpiritLeapEffect.new()
	var stats := _stats([leap] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_lead(3, enemies, stats)
	_spell.on_blink()
	assert_eq(_frames_to_attack(enemies, stats), 1)
	_spell.is_main = false
	_lead(3, enemies, stats)
	_spell.on_blink()
	assert_gt(_frames_to_attack(enemies, stats), 1)


## Letztes Geleit: Unter 35 % Leben heilt jeder Stoß 0,5 %, höchstens 3 % je Takt; nur am
## Hauptzauber.
func test_last_escort_heals_below_the_threshold() -> void:
	var escort := LastEscortEffect.new()
	escort.life_percent = 35.0
	escort.heal_percent = 0.5
	escort.max_heal_percent = 3.0
	var stats := _stats([escort] as Array[AbilityUpgradeEffect])
	stats.companion_shape.extra_spirits = 6
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_spell.life_fraction = 0.5
	_lead(1, enemies, stats)
	assert_eq(_spell.take_heal_percent(), 0.0)
	_spell.life_fraction = 0.3
	_lead(12, enemies, stats)
	assert_almost_eq(_spell.take_heal_percent(), 3.0, TOLERANCE, "8 Stöße, gedeckelt")


## Funkenmeer: Erlischt ein Geist, stoßen zwei Funken mit 50 % auf die beiden nächsten Gegner.
func test_spark_sea_bursts_a_fading_spirit_into_sparks() -> void:
	var sea := SparkSeaEffect.new()
	sea.spark_count = 2
	sea.damage_percent = 50.0
	var stats := _stats([_swarm(), sea] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(110, 20)), _enemy("c", Vector2(100, 200))
	]
	_lead(59, enemies, stats)
	var hits := _lead(1, enemies, stats)
	var sparks: Array[String] = []
	for hit in hits:
		sparks.append(hit.target_id)
		assert_almost_eq(hit.amount, stats.damage_per_hit * 0.5 * 0.6, TOLERANCE)
	assert_eq(sparks, ["a", "b"] as Array[String])


## Titan: Der Koloss bildet sich nach dem Erlöschen sofort neu; Stufe 2: +25 %.
func test_the_titan_never_fades() -> void:
	var titan := TitanEffect.new()
	var stats := _stats([_colossus(), titan] as Array[AbilityUpgradeEffect])
	_lead(121, [] as Array[TargetCandidate], stats)
	assert_true(_spell.get_pack().is_alive(0))
	before_each()
	var strong := TitanEffect.new()
	strong.damage_percent = 25.0
	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var hits := _lead(
		1,
		[_enemy("a", Vector2(100, 0))] as Array[TargetCandidate],
		_stats([_colossus(), titan, strong] as Array[AbilityUpgradeEffect])
	)
	assert_almost_eq(hits[0].amount, plain.damage_per_hit * 2.0 * 1.25, TOLERANCE)


## Lichterbrut: Jede Kugel, die trifft, lässt ein Irrlicht, das im Takt mit 30 % schießt; höchstens
## 4; seine Kugeln lassen keine weiteren.
func test_wisp_brood_leaves_small_wisps_that_shoot() -> void:
	var brood := WispBroodEffect.new()
	brood.lifetime_ms = 3000.0
	brood.damage_percent = 30.0
	brood.max_count = 4
	var stats := _stats([_wisps(), brood] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_lead(4, enemies, stats)
	assert_eq(_spell.get_orbs().get_wisp_positions().size(), 2)
	var hits := _lead(12, enemies, stats)
	var small := 0
	for hit in hits:
		if is_equal_approx(hit.amount, stats.damage_per_hit * 0.3):
			small += 1
	assert_eq(small, 2, "jedes Irrlicht eine Kugel im Takt")
	assert_eq(_spell.get_orbs().get_wisp_positions().size(), 4)
	_lead(24, enemies, stats)
	assert_true(_spell.get_orbs().get_wisp_positions().size() <= 4)
