extends GutTest

# Neu (PRD Talentbäume der Zauber 7.2, Etappe 10 Teil 2): die Formen des Glutstrahls (Prisma,
# Schweißbrenner, Leuchtfeuer), ihre Vertiefungen (Brechung, Vorgewärmt, Gegenlicht), die Ränge 6
# und 8 (Hitzeschild, Kühler Kopf, Funkenhitze; Funkenschritt, Wärmequelle) und die Meisterkarten
# (Spektrum, Plasmaflamme, Feuermühle). Die erwarteten Werte kommen aus den Feldern der Effekte und
# der echten Config des Glutstrahls.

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


## Die Werte des Glutstrahls mit diesen Talenten; `crit_chance` 0 (Treffer ohne Zufall) oder 1.
func _stats(
	talents: Array[AbilityUpgradeEffect], crit_chance: float = 0.0
) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(
		ATTACK_DAMAGE, crit_chance, 2.0, 0.0, 0.0, ATTACK_DAMAGE
	)
	return AbilityStats.compute(
		_config, character, [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _burn(
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(_spell.channel(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


func _hits_on(hits: Array[AbilityHit], target_id: String) -> Array[AbilityHit]:
	var on_target: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == target_id:
			on_target.append(hit)
	return on_target


## Die Treffer des letzten Takts: alle Treffer ab dem letzten Treffer am Ziel `target_id`.
func _last_tick(hits: Array[AbilityHit], target_id: String) -> Array[AbilityHit]:
	for index in range(hits.size() - 1, -1, -1):
		if hits[index].target_id == target_id:
			return hits.slice(index)
	return [] as Array[AbilityHit]


func _prism() -> PrismEffect:
	var prism := PrismEffect.new()
	prism.beam_count = 2
	prism.damage_percent = 35.0
	prism.max_beams = 4
	return prism


func _refraction() -> RefractionEffect:
	var refraction := RefractionEffect.new()
	refraction.beam_count = 3
	refraction.max_beams = 5
	return refraction


func _torch() -> WeldingTorchEffect:
	var torch := WeldingTorchEffect.new()
	torch.range_percent = 50.0
	torch.cone_deg = 30.0
	torch.heat_factor = 2.0
	torch.max_targets = 8
	return torch


func _beacon() -> BeaconEffect:
	var beacon := BeaconEffect.new()
	beacon.round_ms = 2000.0
	beacon.tick_count = 5
	return beacon


## Ein Ziel und fünf Gegner um es herum, nach Abstand zum Ziel (a am nächsten).
func _crowd() -> Array[TargetCandidate]:
	return (
		[
			_enemy("target", Vector2(150, 0)),
			_enemy("a", Vector2(150, 20)),
			_enemy("b", Vector2(150, -30)),
			_enemy("c", Vector2(150, 40)),
			_enemy("d", Vector2(150, -50)),
			_enemy("e", Vector2(150, 60)),
		]
		as Array[TargetCandidate]
	)


func _ids(hits: Array[AbilityHit]) -> Array[String]:
	var ids: Array[String] = []
	for hit in hits:
		ids.append(hit.target_id)
	return ids


## Prisma: zwei Nebenstrahlen mit 35 % auf die nächsten Gegner am Ziel, Nebentakte. Jeder heizt auf
## seinem Ziel auf: Wer von Anfang an getroffen wird, ist so heiß wie das Ziel; ein neues Nebenziel
## beginnt bei 0.
func test_prism_side_beams_heat_up_on_their_own_targets() -> void:
	var stats := _stats([_prism()] as Array[AbilityUpgradeEffect])
	var tick := stats.damage_per_hit
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(150, 0)), _enemy("a", Vector2(150, 20))
	]
	var hits := _burn(140, enemies, stats)
	var first := _hits_on(hits, "a")[0]
	assert_almost_eq(first.amount, tick * 0.35, TOLERANCE)
	assert_true(first.is_minor_tick)
	var last_tick := _last_tick(hits, "target")
	assert_eq(_ids(last_tick), ["target", "a"] as Array[String])
	assert_gt(last_tick[0].amount, tick * 1.3, "das Ziel ist nach über 2 s heiß")
	assert_almost_eq(last_tick[1].amount, last_tick[0].amount * 0.35, TOLERANCE)

	enemies.append(_enemy("b", Vector2(150, -30)))
	var later := _burn(20, enemies, stats)
	assert_almost_eq(_hits_on(later, "b")[0].amount, tick * 0.35, TOLERANCE, "neu: kalt")
	assert_gt(_hits_on(later, "a")[0].amount, tick * 0.35 * 1.3, "a bleibt heiß")


## Mit Streulicht zählen die Nebenstrahlen zusammen: höchstens 4, mit Brechung (drei eigene)
## höchstens 5. Die des Prismas nehmen die nächsten Gegner, die übrigen sind die der Rune.
func test_prism_and_scatter_light_share_a_limit() -> void:
	var stats := _stats([_prism()] as Array[AbilityUpgradeEffect])
	stats.beam_shape.split_count = 3
	stats.beam_shape.split_damage_percent = 25.0
	var tick := stats.damage_per_hit
	var hits := _last_tick(_burn(1, _crowd(), stats), "target")
	assert_eq(_ids(hits), ["target", "a", "b", "c", "d"] as Array[String])
	var shares: Array[float] = [0.35, 0.35, 0.25, 0.25]
	for index in shares.size():
		assert_almost_eq(hits[index + 1].amount, tick * shares[index], TOLERANCE, str(index))

	before_each()
	var refracted := _stats([_prism(), _refraction()] as Array[AbilityUpgradeEffect])
	refracted.beam_shape.split_count = 3
	refracted.beam_shape.split_damage_percent = 25.0
	var five := _last_tick(_burn(1, _crowd(), refracted), "target")
	assert_eq(_ids(five), ["target", "a", "b", "c", "d", "e"] as Array[String])
	assert_almost_eq(five[3].amount, tick * 0.35, TOLERANCE, "drei des Prismas")
	assert_almost_eq(five[4].amount, tick * 0.25, TOLERANCE)


## Spektrum: Die Nebenstrahlen tragen die beiden Elemente, die der Strahl nicht hat (Frost, Blitz),
## der dritte (Brechung) wieder Feuer; Stufe 2: 50 % statt 35 %.
func test_spectrum_gives_the_side_beams_the_other_elements() -> void:
	var spectrum := SpectrumEffect.new()
	var stats := _stats([_prism(), _refraction(), spectrum] as Array[AbilityUpgradeEffect])
	var hits := _last_tick(_burn(1, _crowd(), stats), "target")
	var elements: Array[Element.Kind] = []
	for hit in hits:
		elements.append(hit.element)
	var expected: Array[Element.Kind] = [
		Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING, Element.Kind.FIRE
	]
	assert_eq(elements, expected)

	before_each()
	var stage_two := SpectrumEffect.new()
	stage_two.damage_percent = 50.0
	var stronger := _stats([_prism(), spectrum, stage_two] as Array[AbilityUpgradeEffect])
	var side := _last_tick(_burn(1, _crowd(), stronger), "target")[1]
	assert_almost_eq(side.amount, stronger.damage_per_hit * 0.5, TOLERANCE)


## Schweißbrenner: halbe Reichweite, doppeltes Aufheizen, und jeder Gegner im Kegel von 30° nimmt
## den Takt mit der Hitze des Ziels als Nebentakt, höchstens 8 je Takt mit dem Ziel.
func test_the_welding_torch_burns_a_short_hot_cone() -> void:
	var stats := _stats([_torch()] as Array[AbilityUpgradeEffect])
	assert_almost_eq(EmberBeamStartSpell.get_range(stats), _config.base_range_px * 0.5, TOLERANCE)
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(100, 0)),
		_enemy("cone", Vector2(140, 20)),
		_enemy("aside", Vector2(100, 60)),
		_enemy("far", Vector2(250, 0)),
	]
	var hits := _burn(70, enemies, stats)
	var last := _last_tick(hits, "target")
	# 69 Bilder auf dem Ziel: 1.104 ms, doppelt so schnell: 4 Stufen.
	var heat := 1.0 + floorf(69.0 * FRAME_MS * 2.0 / _config.heat_step_ms) * 0.1
	assert_almost_eq(last[0].amount, stats.damage_per_hit * heat, TOLERANCE)
	assert_eq(_ids(last), ["target", "cone"] as Array[String])
	assert_almost_eq(last[1].amount, last[0].amount, TOLERANCE)
	assert_true(last[1].is_minor_tick)
	assert_true(_hits_on(hits, "aside").is_empty())
	assert_true(_hits_on(hits, "far").is_empty())

	before_each()
	var row: Array[TargetCandidate] = [_enemy("target", Vector2(60, 0))]
	for index in 10:
		row.append(_enemy("row_%d" % index, Vector2(70 + 10 * index, 0)))
	assert_eq(_last_tick(_burn(1, row, stats), "target").size(), 8)

	# Nachbesserung 10: Mit Streulicht nimmt ein Gegner im Kegel nur seinen Nebentakt des Kegels,
	# nicht dazu den Nebenstrahl der Rune.
	before_each()
	var split := SplitBeamEffect.new()
	split.extra_targets = 2
	split.damage_percent = 40.0
	var with_split := _stats([_torch(), split] as Array[AbilityUpgradeEffect])
	var last_split := _last_tick(_burn(70, enemies, with_split), "target")
	assert_eq(_hits_on(last_split, "cone").size(), 1)
	assert_almost_eq(_hits_on(last_split, "cone")[0].amount, last_split[0].amount, TOLERANCE)


## Vorgewärmt: Stirbt das Ziel, wechselt der Brenner auf einen Gegner, der schon im Kegel war, und
## behält die volle Hitze. Ohne Vorgewärmt nimmt er den nächsten Gegner und beginnt kalt.
func test_preheated_keeps_the_heat_on_a_target_from_the_cone() -> void:
	var heats: Array[float] = []
	for with_preheat: bool in [true, false]:
		before_each()
		var talents: Array[AbilityUpgradeEffect] = [_torch()]
		if with_preheat:
			var preheat := PreheatEffect.new()
			preheat.keep_percent = 100.0
			talents.append(preheat)
		var stats := _stats(talents)
		var enemies: Array[TargetCandidate] = [
			_enemy("target", Vector2(100, 0)),
			_enemy("cone", Vector2(140, 20)),
			_enemy("near", Vector2(0, 120)),
		]
		_burn(70, enemies, stats)
		enemies.remove_at(0)
		var after := _burn(10, enemies, stats)
		var main := after[0]
		heats.append(main.amount / stats.damage_per_hit)
		assert_eq(main.target_id, "cone" if with_preheat else "near")
	assert_gte(heats[0], 1.4 - TOLERANCE, "volle Hitze behalten")
	assert_almost_eq(heats[1], 1.0, TOLERANCE, "kalt")


## Plasmaflamme: Mit dem Brenner steigt die Hitze bis +200 % (Überhitzen nicht gewählt); Stufe 2:
## ohne Verlangsamung beim Strahlen. Ohne Brenner ändert die Karte nichts.
func test_plasma_flame_raises_the_heat_of_the_torch() -> void:
	var plasma := PlasmaFlameEffect.new()
	plasma.max_heat_percent = 200.0
	var stats := _stats([_torch(), plasma] as Array[AbilityUpgradeEffect])
	var hits := _burn(400, [_enemy("target", Vector2(100, 0))] as Array[TargetCandidate], stats)
	assert_almost_eq(hits[-1].amount, stats.damage_per_hit * 3.0, TOLERANCE)
	assert_almost_eq(_spell.get_move_speed_factor(), _config.get_move_speed_factor(), TOLERANCE)

	before_each()
	var without_slow := PlasmaFlameEffect.new()
	without_slow.max_heat_percent = 200.0
	without_slow.without_slow = true
	var fast := _stats([_torch(), plasma, without_slow] as Array[AbilityUpgradeEffect])
	_burn(1, [_enemy("target", Vector2(100, 0))] as Array[TargetCandidate], fast)
	assert_eq(_spell.get_move_speed_factor(), 1.0)

	before_each()
	var plain := _stats([plasma] as Array[AbilityUpgradeEffect])
	var plain_hits := _burn(
		400, [_enemy("target", Vector2(100, 0))] as Array[TargetCandidate], plain
	)
	assert_almost_eq(plain_hits[-1].amount, plain.damage_per_hit * 2.0, TOLERANCE)


## Leuchtfeuer: Der Strahl kreist (eine Runde in 2 s) und trifft jeden Gegner, den er überstreicht,
## einmal je Runde mit dem Schaden von 5 Takten als vollem Treffer. Er brennt nur mit einem Gegner
## in Reichweite und macht die Figur nicht langsamer. Gegenlicht: ein zweiter Strahl gegenüber.
func test_the_beacon_circles_and_hits_once_per_round() -> void:
	var stats := _stats([_beacon()] as Array[AbilityUpgradeEffect])
	var enemy := _enemy("x", Vector2.from_angle(0.5) * 200.0)
	assert_true(
		_burn(60, [_enemy("away", Vector2(600, 0))] as Array[TargetCandidate], stats).is_empty()
	)
	assert_false(_spell.is_burning())

	var hits := _burn(240, [enemy] as Array[TargetCandidate], stats)
	assert_eq(hits.size(), 2, "3,84 s: zwei Runden")
	assert_almost_eq(hits[0].amount, stats.damage_per_hit * 5.0, TOLERANCE)
	assert_false(hits[0].is_minor_tick)
	assert_eq(hits[0].element, Element.Kind.FIRE)
	assert_eq(_spell.get_move_speed_factor(), 1.0)

	before_each()
	var counter := CounterLightEffect.new()
	counter.beam_count = 2
	var twin := _stats([_beacon(), counter] as Array[AbilityUpgradeEffect])
	assert_eq(_burn(240, [enemy] as Array[TargetCandidate], twin).size(), 4)


## Feuermühle: Überstrichene werden 40 px in Drehrichtung gestoßen (quer zum Strahl); Stufe 2: eine
## Runde in 1,5 s.
func test_the_fire_mill_pushes_and_turns_faster() -> void:
	var mill := FireMillEffect.new()
	mill.push_px = 40.0
	var stats := _stats([_beacon(), mill] as Array[AbilityUpgradeEffect])
	var enemy := _enemy("x", Vector2.from_angle(0.5) * 200.0)
	var hits := _burn(240, [enemy] as Array[TargetCandidate], stats)
	assert_almost_eq(hits[0].push.length(), 40.0, TOLERANCE)
	assert_almost_eq(hits[0].push.dot(Vector2.from_angle(0.5)), 0.0, TOLERANCE)
	assert_gt(hits[0].push.dot(Vector2.from_angle(0.5 + PI / 2.0)), 0.0)

	before_each()
	var faster := FireMillEffect.new()
	faster.push_px = 40.0
	faster.round_ms = 1500.0
	var quick := _stats([_beacon(), mill, faster] as Array[AbilityUpgradeEffect])
	assert_eq(_burn(240, [enemy] as Array[TargetCandidate], quick).size(), 3)


## Hitzeschild: bei voller Hitze 15 % weniger Schaden an der Figur, nur am Hauptzauber.
func test_heat_shield_lowers_the_damage_at_full_heat() -> void:
	var shield := HeatShieldEffect.new()
	shield.percent = 15.0
	var stats := _stats([shield] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(100, 0))]
	_burn(100, enemies, stats)
	assert_eq(_spell.get_damage_taken_factor(), 1.0, "noch nicht voll")
	_burn(250, enemies, stats)
	assert_almost_eq(_spell.get_damage_taken_factor(), 0.85, TOLERANCE)
	_spell.is_main = false
	assert_eq(_spell.get_damage_taken_factor(), 1.0)

	# Nachbesserung 10: Mit Leuchtfeuer (ohne Hitze) schützt er, solange die Strahlen kreisen.
	before_each()
	var circling := _stats([_beacon(), shield] as Array[AbilityUpgradeEffect])
	_burn(1, enemies, circling)
	assert_almost_eq(_spell.get_damage_taken_factor(), 0.85, TOLERANCE)
	_burn(1, [] as Array[TargetCandidate], circling)
	assert_eq(_spell.get_damage_taken_factor(), 1.0, "ohne Gegner kreist es nicht")


## Kühler Kopf: beim Strahlen 10 % statt 20 % langsamer.
func test_cool_head_slows_the_figure_less() -> void:
	var cool := CoolHeadEffect.new()
	cool.slow_percent = 10.0
	var stats := _stats([cool] as Array[AbilityUpgradeEffect])
	_burn(1, [_enemy("target", Vector2(100, 0))] as Array[TargetCandidate], stats)
	assert_almost_eq(_spell.get_move_speed_factor(), 0.9, TOLERANCE)


## Funkenhitze: Jeder kritische Takt am Ziel bringt eine Stufe, höchstens 2 je Sekunde.
func test_spark_heat_adds_steps_for_crits() -> void:
	var spark := SparkHeatEffect.new()
	spark.max_per_s = 2
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(100, 0))]
	_burn(70, enemies, _stats([] as Array[AbilityUpgradeEffect], 1.0))
	var plain := _spell.get_heat_fraction()
	before_each()
	_burn(70, enemies, _stats([spark] as Array[AbilityUpgradeEffect], 1.0))
	var extra := _spell.get_heat_fraction() - plain
	assert_between(extra, 0.2 - TOLERANCE, 0.3 + TOLERANCE, "2 bis 3 Stufen in 1,1 s")


## Funkenschritt: Nach einem Blink beginnt der Strahl am nächsten Ziel mit voller Hitze; nur am
## Hauptzauber.
func test_spark_step_starts_with_full_heat_after_a_blink() -> void:
	var step := SparkStepEffect.new()
	var stats := _stats([step] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(100, 0))]
	_spell.on_blink()
	_burn(1, enemies, stats)
	assert_eq(_spell.get_heat_fraction(), 1.0)

	before_each()
	_spell.is_main = false
	_spell.on_blink()
	_burn(1, enemies, stats)
	assert_eq(_spell.get_heat_fraction(), 0.0)


## Wärmequelle: jede volle Sekunde auf demselben Ziel 0,5 % Leben, bei voller Hitze 1 %; mit
## Leuchtfeuer je Sekunde mit einem Treffer 0,5 %. Nur am Hauptzauber.
func test_heat_source_heals_per_second_on_the_same_target() -> void:
	var source := HeatSourceEffect.new()
	source.heal_percent = 0.5
	source.full_heat_heal_percent = 1.0
	var stats := _stats([source] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("target", Vector2(100, 0))]
	_burn(70, enemies, stats)
	assert_almost_eq(_spell.take_heal_percent(), 0.5, TOLERANCE)
	_burn(260, enemies, stats)
	_spell.take_heal_percent()
	_burn(63, enemies, stats)
	assert_almost_eq(_spell.take_heal_percent(), 1.0, TOLERANCE, "volle Hitze")

	before_each()
	var circling := _stats([_beacon(), source] as Array[AbilityUpgradeEffect])
	_burn(240, [_enemy("x", Vector2.from_angle(0.5) * 200.0)] as Array[TargetCandidate], circling)
	assert_almost_eq(_spell.take_heal_percent(), 1.0, TOLERANCE, "zwei Sekunden mit Treffer")

	before_each()
	_spell.is_main = false
	_burn(70, enemies, stats)
	assert_eq(_spell.take_heal_percent(), 0.0)
