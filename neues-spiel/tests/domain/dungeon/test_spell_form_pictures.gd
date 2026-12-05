extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13a): Was die Anzeige von den Formen der Frostlanze und
# des Glutstrahls wissen muss. Der Glutstrahl beschreibt je Bild seine Form (`EmberBeamPicture`:
# Nebenstrahlen des Prismas mit eigener Hitze und Element, Kegel des Schweißbrenners, kreisende
# Strahlen des Leuchtfeuers); die Lanzen eines Fächers kennen ihren Platz im Fächer und die
# Entfernung zum Ziel (Bogen), der Frostkern und die Frostkaskade melden, wo sie platzen. Erwartete
# Werte aus den Feldern der Effekte und den echten Configs.

const BEAM_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const FIREBALL_PATH: String = "res://src/config/fireball_config.tres"
const FRAME_MS: float = 16.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const WORLD: Vector2 = Vector2(4000.0, 4000.0)
const MAX_FRAMES: int = 400
const TOLERANCE: float = 0.001

var _beam_config: EmberBeamConfig
var _lance_config: FrostLanceConfig
var _fireball: FireballConfig
var _rng: RandomNumberGenerator


func before_all() -> void:
	_beam_config = load(BEAM_PATH) as EmberBeamConfig
	_lance_config = load(LANCE_PATH) as FrostLanceConfig
	_fireball = load(FIREBALL_PATH) as FireballConfig


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0)


func _beam_stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_beam_config, _character(), [] as Array[AbilityUpgradeEffect], null, talents
	)


func _lance_stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_lance_config, _character(), [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _crowd() -> Array[TargetCandidate]:
	return (
		[
			_enemy("target", Vector2(150, 0)),
			_enemy("a", Vector2(150, 20)),
			_enemy("b", Vector2(150, -30)),
			_enemy("c", Vector2(150, 40)),
		]
		as Array[TargetCandidate]
	)


func _burn(
	spell: EmberBeamStartSpell,
	frames: int,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> void:
	for _frame in frames:
		spell.channel(FRAME_MS, ORIGIN, enemies, stats, _rng)


func _prism() -> PrismEffect:
	var prism := PrismEffect.new()
	prism.beam_count = 2
	prism.damage_percent = 35.0
	prism.max_beams = 4
	return prism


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


## Ohne Form: kein Prisma, kein Kegel, kein Leuchtfeuer; die Ziele wie bisher in `get_beam_ends`.
func test_without_form_the_picture_has_only_the_main_beam() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	_burn(spell, 3, _crowd(), _beam_stats([] as Array[AbilityUpgradeEffect]))

	var picture := spell.get_picture()
	assert_eq(picture.form, EmberBeamTalents.Form.NONE)
	assert_eq(picture.prism_ends.size(), 0)
	assert_eq(picture.cone_deg, 0.0)
	assert_eq(picture.beacon_angles.size(), 0)
	assert_eq(spell.get_beam_ends().size(), 1)


## Prisma: zwei Nebenstrahlen auf die Nächsten am Ziel, jeder mit seiner eigenen Hitze (0 bis 1).
## Ein Nebenziel, das später dazukommt, ist kälter als eins, das von Anfang an brennt.
func test_the_prism_shows_its_side_beams_with_their_own_heat() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	var stats := _beam_stats([_prism()] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("target", Vector2(150, 0)), _enemy("a", Vector2(150, 20))
	]
	_burn(spell, 140, enemies, stats)
	enemies.append(_enemy("b", Vector2(150, -30)))
	_burn(spell, 2, enemies, stats)

	var picture := spell.get_picture()
	assert_eq(picture.form, EmberBeamTalents.Form.PRISM)
	assert_eq(
		picture.prism_ends,
		PackedVector2Array([ORIGIN + Vector2(150, 20), ORIGIN + Vector2(150, -30)])
	)
	assert_eq(picture.prism_heat.size(), 2)
	assert_gt(picture.prism_heat[0], 0.3, "a brennt seit über 2 s")
	assert_lt(picture.prism_heat[1], picture.prism_heat[0], "b ist neu")
	assert_eq(picture.prism_elements, [Element.Kind.NONE, Element.Kind.NONE] as Array[Element.Kind])


## Spektrum färbt die Nebenstrahlen des Prismas in den beiden Elementen, die der Strahl nicht hat.
func test_spectrum_colors_the_prism_beams_in_the_other_elements() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	var spectrum := SpectrumEffect.new()
	_burn(spell, 3, _crowd(), _beam_stats([_prism(), spectrum] as Array[AbilityUpgradeEffect]))

	assert_eq(
		spell.get_picture().prism_elements,
		[Element.Kind.FROST, Element.Kind.LIGHTNING] as Array[Element.Kind]
	)


## Schweißbrenner: der Kegel mit der Öffnung des Talents und der Reichweite des Brenners (halbe
## Reichweite der Config); die Gegner im Kegel stehen als Kegel-Ziele, nicht als Nebenstrahlen.
func test_the_welding_torch_shows_its_cone() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	var torch := _torch()
	var stats := _beam_stats([torch] as Array[AbilityUpgradeEffect])
	_burn(spell, 3, _crowd(), stats)

	var picture := spell.get_picture()
	assert_eq(picture.form, EmberBeamTalents.Form.WELDING_TORCH)
	assert_almost_eq(picture.cone_deg, torch.cone_deg, TOLERANCE)
	assert_almost_eq(
		picture.range_px, _beam_config.base_range_px * torch.range_percent / 100.0, TOLERANCE
	)
	assert_eq(picture.cone_ends.size(), 3, "a, b und c stehen im Kegel")
	assert_eq(picture.prism_ends.size(), 0)


## Leuchtfeuer: die Strahlen zeigen von der Figur weg, mit der vollen Reichweite; mit Gegenlicht
## zwei gegenüber.
func test_the_beacon_shows_its_circling_beams_from_the_figure() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	var counter := CounterLightEffect.new()
	_burn(spell, 3, _crowd(), _beam_stats([_beacon(), counter] as Array[AbilityUpgradeEffect]))

	var picture := spell.get_picture()
	assert_eq(picture.form, EmberBeamTalents.Form.BEACON)
	assert_eq(picture.beacon_origin, ORIGIN)
	assert_almost_eq(picture.range_px, _beam_config.base_range_px, TOLERANCE)
	assert_eq(picture.beacon_angles.size(), 2)
	assert_almost_eq(
		absf(angle_difference(picture.beacon_angles[0], picture.beacon_angles[1])), PI, TOLERANCE
	)


## Geht der Strahl aus, ist auch die Form weg.
func test_a_stopped_beam_has_an_empty_picture() -> void:
	var spell := EmberBeamStartSpell.create(_beam_config, 0)
	_burn(spell, 3, _crowd(), _beam_stats([_beacon()] as Array[AbilityUpgradeEffect]))

	spell.stop()

	assert_eq(spell.get_picture().beacon_angles.size(), 0)


func _fan(count: int) -> LanceFanEffect:
	var fan := LanceFanEffect.new()
	fan.lance_count = count
	fan.damage_percent = 45.0
	fan.delay_ms = 100.0
	fan.max_lances = 15
	return fan


## Eisspeer-Fächer: Jede Lanze kennt ihren Platz im Fächer (links -1, Mitte 0, rechts 1); die
## Lanzen eines Fächers teilen sich die Entfernung zum Ziel, die der Wurf mitgibt.
func test_fan_lances_know_their_place_and_the_reach_of_the_throw() -> void:
	var weapon := (
		preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn").instantiate()
		as DungeonFireball
	)
	add_child_autofree(weapon)
	weapon.is_muted = true
	var spell := FrostLanceStartSpell.create(weapon.get_shots(), _lance_config)
	var stats := spell.adapt(_lance_stats([_fan(3)] as Array[AbilityUpgradeEffect]), 1.0)

	weapon.launch_shot(stats, 0.0, ORIGIN, _rng, 260.0)
	var lances: Array[FireballFlight] = []
	for _frame in MAX_FRAMES:
		for flight in weapon.get_shots().get_flights():
			if not lances.has(flight):
				lances.append(flight)
		if lances.size() >= 3:
			break
		weapon.advance(FRAME_MS, [] as Array[TargetCandidate], WORLD)

	assert_eq(lances.size(), 3)
	var sides: Array[float] = []
	for flight in lances:
		sides.append(flight.lance.fan_side)
		assert_eq(flight.lance.fan, lances[0].lance.fan)
	assert_eq(sides, [-1.0, 0.0, 1.0] as Array[float])
	assert_eq(lances[0].lance.fan.reach_px, 260.0)


## Sternfächer: fünf Lanzen verteilen sich gleichmäßig von -1 bis 1.
func test_a_star_fan_spreads_five_lances_evenly() -> void:
	var talents := (
		AbilityEffectTally.from_effects([_fan(5)] as Array[AbilityUpgradeEffect]).lance_talents
	)
	var flights: Array[FireballFlight] = []
	for index in 5:
		flights.append(FireballFlight.launch(ORIGIN, 0.0, 400.0, DamageRoll.create(1.0, false)))
		flights[index].element = Element.Kind.FROST

	FrostLanceShots.prepare(flights, _lance_config, talents, null, FrostLanceMark.Cast.new(), null)

	var sides: Array[float] = []
	for flight in flights:
		sides.append(flight.lance.fan_side)
	assert_eq(sides, [-1.0, -0.5, 0.0, 0.5, 1.0] as Array[float])


## Frostkern: Am ersten Treffer meldet die Lanze, wo sie in Kälte platzt und wie weit; einmal
## abgeholt, ist die Meldung weg.
func test_the_frost_core_reports_where_it_bursts() -> void:
	var core := FrostCoreEffect.new()
	core.radius_px = 110.0
	var shots := DungeonFireballShots.create(_fireball)
	FrostLanceStartSpell.create(shots, _lance_config)
	var stats := _lance_stats([core] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("1", ORIGIN + Vector2(200, 0), 16.0),
		TargetCandidate.create("2", ORIGIN + Vector2(230, 60), 16.0),
	]

	shots.launch_shot(stats, 0.0, ORIGIN, _rng)
	var flashes: Array[FrostLanceGround.Flash] = []
	for _frame in MAX_FRAMES:
		shots.advance(FRAME_MS, enemies, WORLD)
		flashes.append_array(shots.lance_ground.take_flashes())
		if shots.get_flights().is_empty():
			break

	assert_eq(flashes.size(), 1)
	assert_almost_eq(flashes[0].radius_px, core.radius_px, TOLERANCE)
	assert_lt(flashes[0].position.distance_to(enemies[0].position), 40.0)
	assert_eq(shots.lance_ground.take_flashes().size(), 0)


## Frostkaskade: Ein kleiner Frostkern meldet sich mit dem Umkreis der Kaskade.
func test_a_cascade_burst_reports_its_own_radius() -> void:
	var core := FrostCoreEffect.new()
	core.radius_px = 110.0
	var cascade := FrostCascadeEffect.new()
	var ground := FrostLanceGround.new()
	var mark := FrostLanceMark.create(
		(
			AbilityEffectTally
			. from_effects([core, cascade] as Array[AbilityUpgradeEffect])
			. lance_talents
		),
		true
	)
	var hit := AbilityHit.create("1", 0.0)
	hit.lance = mark
	ground.queue_burst(ORIGIN, "1", hit)

	ground.advance(FRAME_MS, [] as Array[TargetCandidate])

	var flashes := ground.take_flashes()
	assert_eq(flashes.size(), 1)
	assert_eq(flashes[0].position, ORIGIN)
	assert_almost_eq(flashes[0].radius_px, mark.talents.cascade_radius_px, TOLERANCE)
