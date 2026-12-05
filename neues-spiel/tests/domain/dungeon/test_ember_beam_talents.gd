extends GutTest

# Neu (PRD Talentbäume der Zauber 7.2, Etappe 10 Teil 1): die Glutstrahl-Talente der Ränge 1 bis 3
# im Dungeon (Glutfaden, Fernglut; Überhitzen, Übersprung, Verankert; Glutausbruch, Streifglut,
# Festbrennen). Die erwarteten Werte kommen aus den Feldern der Effekte und der echten Config des
# Glutstrahls, nicht aus dem Code des Zaubers.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const FRAME_MS: float = 16.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001

var _config: EmberBeamConfig
var _spell: EmberBeamStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func before_each() -> void:
	_spell = EmberBeamStartSpell.create(_config, 0)
	_spell.is_main = true
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)


## Die Werte des Glutstrahls mit diesen Talenten (ohne Krit).
func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config, _character(), [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


## Brennt `frames` Bilder von `origin` aus und sammelt alle Treffer.
func _burn(
	frames: int,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	origin: Vector2 = ORIGIN
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(_spell.channel(FRAME_MS, origin, enemies, stats, _rng))
	return hits


## Brennt `frames` Bilder und läuft dabei je Bild einen Schritt nach unten (die Figur bewegt sich).
func _burn_moving(
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for frame in frames:
		var origin := ORIGIN + Vector2(0.0, 0.1 * frame)
		hits.append_array(_spell.channel(FRAME_MS, origin, enemies, stats, _rng))
	return hits


func _hits_on(hits: Array[AbilityHit], target_id: String) -> Array[AbilityHit]:
	var on_target: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == target_id:
			on_target.append(hit)
	return on_target


func _overheat() -> OverheatEffect:
	var overheat := OverheatEffect.new()
	overheat.extra_percent = 50.0
	overheat.step_ms = 1000.0
	return overheat


func _anchored() -> AnchoredBeamEffect:
	var anchored := AnchoredBeamEffect.new()
	anchored.standing_ms = 500.0
	anchored.tick_speed_percent = 20.0
	return anchored


## Glutfaden (Rang 1): +10 % Schaden, wie Glutkraft, Hochspannung und Glutdruck.
func test_ember_thread_adds_ten_percent_damage() -> void:
	var thread := DamageBonusEffect.new()
	thread.percent = 10.0

	var plain := _stats([] as Array[AbilityUpgradeEffect])
	var stronger := _stats([thread] as Array[AbilityUpgradeEffect])

	assert_almost_eq(stronger.damage_per_hit, plain.damage_per_hit * 1.1, TOLERANCE)


## Fernglut (Rang 1): +15 % Reichweite (380 → 437), mit Bündelung multipliziert.
func test_far_glow_reaches_further_and_multiplies_with_focus() -> void:
	var far := BeamRangeEffect.new()
	far.range_percent = 15.0
	var stats := _stats([far] as Array[AbilityUpgradeEffect])
	var expected := _config.base_range_px * 1.15
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(expected - 5.0, 0))]

	assert_almost_eq(EmberBeamStartSpell.get_range(stats), expected, 0.001)
	assert_eq(_burn(1, enemies, stats).size(), 1)
	assert_eq(_burn(1, enemies, _stats([] as Array[AbilityUpgradeEffect])).size(), 0)
	stats.beam_shape = BeamShape.new()
	stats.beam_shape.range_factor = 0.8
	assert_almost_eq(EmberBeamStartSpell.get_range(stats), expected * 0.8, 0.001)


## Überhitzen (Rang 2): Bei voller Hitze (+100 % nach 5 s) steigt sie weiter, eine Stufe je 1 s
## statt je 0,5 s, bis +150 %. Ohne das Talent bleibt sie bei +100 %.
func test_overheat_raises_the_heat_slower_up_to_its_limit() -> void:
	var stats := _stats([_overheat()] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var damage := stats.damage_per_hit
	# Der letzte Takt von 442 Bildern kommt bei 7056 ms: 10 Stufen in 5 s, dann 2056 ms halb so
	# schnell = 2 Stufen.
	var early := _burn(442, enemies, stats)
	# Nach 1000 Bildern (rund 16 s) an der Obergrenze: +150 %.
	var late := _burn(558, enemies, stats)
	var fraction := _spell.get_heat_fraction()
	_spell.stop()
	var plain := _burn(1000, enemies, _stats([] as Array[AbilityUpgradeEffect]))

	assert_almost_eq(early[early.size() - 1].amount, damage * 2.2, TOLERANCE)
	assert_almost_eq(late[late.size() - 1].amount, damage * 2.5, TOLERANCE)
	assert_almost_eq(plain[plain.size() - 1].amount, damage * 2.0, TOLERANCE)
	assert_almost_eq(fraction, 1.0, TOLERANCE, "die Anzeige endet bei voll")


## Übersprung (Rang 2): Wechselt der Strahl das Ziel (hier, weil es stirbt), behält er die Hälfte
## seiner Hitze; ohne das Talent beginnt er bei 0.
func test_jump_over_keeps_half_the_heat_on_a_new_target() -> void:
	var carry := HeatCarryEffect.new()
	carry.keep_percent = 50.0
	var stats := _stats([carry] as Array[AbilityUpgradeEffect])
	_burn(400, [_enemy("a", Vector2(100, 0))] as Array[TargetCandidate], stats)

	var hits := _burn(10, [_enemy("b", Vector2(150, 0))] as Array[TargetCandidate], stats)

	assert_false(hits.is_empty())
	assert_almost_eq(hits[0].amount, stats.damage_per_hit * 1.5, TOLERANCE)


## Verankert (Rang 2): Steht die Figur 0,5 s still, kommt der Takt 20 % schneller (150 → 125 ms).
## In Bewegung und am gebundenen Strahl nicht.
func test_anchored_ticks_faster_while_standing_still() -> void:
	var stats := _stats([_anchored()] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_burn(100, enemies, stats)
	var standing := _burn(250, enemies, stats).size()
	_spell.stop()
	_burn_moving(100, enemies, stats)
	var moving := _burn_moving(250, enemies, stats).size()
	_spell = EmberBeamStartSpell.create(_config, 0)
	_burn(100, enemies, stats)
	var bound := _burn(250, enemies, stats).size()

	var faster := _config.base_cooldown_ms / 1.2
	assert_between(standing, int(4000.0 / faster), int(4000.0 / faster) + 1)
	assert_between(moving, int(4000.0 / _config.base_cooldown_ms), 27)
	assert_between(bound, int(4000.0 / _config.base_cooldown_ms), 27, "nur am Hauptzauber")


## Glutausbruch (Rang 3): Erreicht der Strahl die volle Hitze an seinem Ziel, nehmen alle Gegner im
## Umkreis 90 um das Ziel einmal den Schaden von 5 Takten mit Hitze als vollen Treffer.
func test_heat_outburst_bursts_once_per_target_at_full_heat() -> void:
	var outburst := HeatOutburstEffect.new()
	outburst.radius_px = 90.0
	outburst.tick_count = 5
	var stats := _stats([outburst] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(100, 0)),
		_enemy("near", Vector2(100, 70)),
		_enemy("far", Vector2(100, 250)),
	]
	var burst_amount := stats.damage_per_hit * 2.0 * outburst.tick_count

	var hits := _burn(600, enemies, stats)

	var bursts: Array[AbilityHit] = []
	for hit in hits:
		if hit.amount > stats.damage_per_hit * 3.0:
			bursts.append(hit)
	assert_eq(bursts.size(), 2, "einmal am Ziel und einmal am Nachbarn")
	for burst in bursts:
		assert_ne(burst.target_id, "far")
		assert_almost_eq(burst.amount, burst_amount, TOLERANCE)
		assert_false(burst.is_minor_tick, "ein voller Treffer")
		assert_eq(burst.element, Element.Kind.FIRE)
		assert_eq(burst.source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)


## Streifglut (Rang 3): Gegner auf der Linie zwischen Figur und Ziel nehmen je Takt 30 % eines Takts
## ohne Hitze als Nebentakt, höchstens 6 je Takt.
func test_grazing_ember_hits_up_to_six_enemies_on_the_line() -> void:
	var grazing := GrazingEmberEffect.new()
	grazing.width_px = 24.0
	grazing.damage_percent = 30.0
	grazing.max_targets = 6
	var stats := _stats([grazing] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(320, 0))]
	_burn(5, enemies, stats)
	for index in 8:
		enemies.append(_enemy("line%d" % index, Vector2(40.0 + index * 30.0, 15.0)))
	enemies.append(_enemy("off", Vector2(160, 60)))

	var hits := _burn(20, enemies, stats)
	var ticks := 0
	var grazed: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == "target":
			ticks += 1
		else:
			grazed.append(hit)

	assert_gt(ticks, 0)
	assert_eq(grazed.size(), ticks * grazing.max_targets)
	for hit in grazed:
		assert_ne(hit.target_id, "off")
		assert_almost_eq(hit.amount, stats.damage_per_hit * 0.3, TOLERANCE)
		assert_true(hit.is_minor_tick)
		assert_false(hit.is_crit)
		assert_eq(hit.element, Element.Kind.FIRE)


## Festbrennen (Rang 3): Im Stand ist das Ziel 40 % langsamer, solange der Strahl es trifft; in
## Bewegung und am gebundenen Strahl nicht.
func test_burn_in_slows_the_target_while_standing() -> void:
	var burn_in := BurnInEffect.new()
	burn_in.standing_ms = 500.0
	burn_in.slow_percent = 40.0
	burn_in.slow_ms = 300.0
	var stats := _stats([burn_in] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var standing := _burn(60, enemies, stats)
	_spell.stop()
	var moving := _burn_moving(60, enemies, stats)

	assert_eq(standing[0].slow_percent, 0.0, "noch nicht 0,5 s still")
	assert_eq(standing[standing.size() - 1].slow_percent, burn_in.slow_percent)
	assert_eq(standing[standing.size() - 1].slow_ms, burn_in.slow_ms)
	assert_eq(moving[moving.size() - 1].slow_percent, 0.0)
