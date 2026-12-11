class_name FireballCarriers
extends RefCounted
## Die Träger des Feuerballs (PRD Karten, Builds und Entwicklungen 9.4): Feuerkranz (Glutkugeln
## kreisen um dich und werfen bei jedem Wurf mit) und Himmelsfeuer (jeder n-te Wurf fällt
## zusätzlich von oben auf den Gegner mit dem meisten Leben). Salvenfeuer ist ein Rhythmus und
## steckt in der Abklingzeit (`AbilityStats`, `CastPattern`). Jeder Träger-Wurf ist eine Salve
## mit der vollen Gestalt der Talente (`FireballVolley.launch` mit denselben Werten), nur Ort,
## Richtung und Schaden sind anders. Er zählt nicht als eigener Wurf: kein Blinkfeuer, keine
## Relikt- oder Kunstwerk-Schüsse. Zustand eines Laufs.
##
## Dieselben Träger hat die Frostlanze (Etappe B2), die mit denselben Geschossen fliegt: Eisspiegel
## (Spiegel um dich werfen jede Lanze mit, auf dasselbe Ziel), Eisregen (jede n-te Lanze fällt auf
## den kältesten Gegner) und Kältestau (Würfe werden gesammelt und fliegen im Takt gemeinsam; das
## sind eigene Würfe, keine Träger).

## Kältestau: Abstand der gesammelten Lanzen über der Figur und ihr Winkel zueinander (nur Optik,
## darum hier und nicht in der Config).
const STORED_DISTANCE_PX: float = 38.0
const STORED_SPREAD_RAD: float = 0.32

var _orb_angle_rad: float = 0.0
var _throw_count: int = 0
## Kältestau: gesammelte Würfe und die Zeit bis zum nächsten Takt.
var _stored: int = 0
var _store_wait_ms: float = 0.0


## Dreht die Glutkugeln des Feuerkranzes weiter.
func advance(delta_ms: float, evolution: SpellEvolutionEffect) -> void:
	if evolution == null or not evolution.has_orbs():
		return
	_orb_angle_rad = wrapf(
		_orb_angle_rad + deg_to_rad(evolution.turn_deg_per_s) * delta_ms / 1000.0, 0.0, TAU
	)


## Die Orte der Glutkugeln oder Eisspiegel um `center` (leer ohne), gleichmäßig im Kreis verteilt.
func get_orb_positions(center: Vector2, evolution: SpellEvolutionEffect) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if evolution == null or not evolution.has_orbs():
		return positions
	for orb_index in evolution.count:
		var angle := _orb_angle_rad + TAU * orb_index / evolution.count
		positions.append(center + Vector2.from_angle(angle) * evolution.radius_px)
	return positions


## Die Würfe der Träger zu einem eigenen Wurf der Figur bei `player_position`. `stats` sind die
## Werte dieses Wurfs (mit der Entwicklung in `spell_evolution`). `world` ist der Spielbereich
## (leer = ohne Grenze): Das Himmelsfeuer startet nie über seinem oberen Rand. `target` ist das Ziel
## des eigenen Wurfs (Eisspiegel werfen darauf). Jeder Feuerball trägt `is_carrier`.
func on_throw(
	stats: EffectiveAbilityStats,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	world: Rect2 = Rect2(),
	target: TargetCandidate = null
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	var flights: Array[FireballFlight] = []
	if evolution == null:
		return flights
	match evolution.carrier:
		SpellEvolutionEffect.Carrier.FIRE_RING:
			flights = _throw_from_orbs(stats, player_position, enemies, rng)
		SpellEvolutionEffect.Carrier.ICE_MIRROR:
			flights = _throw_from_orbs(stats, player_position, enemies, rng, target)
		SpellEvolutionEffect.Carrier.SKY_FIRE, SpellEvolutionEffect.Carrier.ICE_RAIN:
			flights = _throw_from_sky(stats, player_position, enemies, rng, world)
	for flight in flights:
		flight.is_carrier = true
	return flights


## Kältestau: Ist der Wurf gesammelt worden (dann fliegt er nicht jetzt)? Höchstens `count` warten;
## ein Wurf darüber hinaus verfällt.
func store_throw(evolution: SpellEvolutionEffect) -> bool:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.COLD_STORE:
		return false
	_stored = mini(_stored + 1, evolution.count)
	return true


## Wie viele Würfe der Kältestau gerade sammelt.
func get_stored_count() -> int:
	return _stored


## Die Träger zum Zeigen: Eisspiegel um `center` und die gesammelten Lanzen des Kältestaus im
## Bogen über der Figur (der Feuerkranz zeigt seine Kugeln über `get_orb_positions`).
func get_markers(center: Vector2, evolution: SpellEvolutionEffect) -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	if evolution == null:
		return markers
	if evolution.carrier == SpellEvolutionEffect.Carrier.ICE_MIRROR:
		for mirror in get_orb_positions(center, evolution):
			markers.append(CarrierMarker.create(mirror, CarrierMarker.Kind.ICE_MIRROR))
	if evolution.carrier != SpellEvolutionEffect.Carrier.COLD_STORE:
		return markers
	for index in _stored:
		var spread := (index - (_stored - 1) / 2.0) * STORED_SPREAD_RAD
		var at := center + Vector2.from_angle(-PI / 2.0 + spread) * STORED_DISTANCE_PX
		markers.append(CarrierMarker.create(at, CarrierMarker.Kind.STORED_LANCE))
	return markers


## Kältestau: Ist der Takt um, fliegen alle gesammelten Würfe von `origin` auf verschiedene Ziele
## (die nächsten zuerst; sind es weniger Ziele, wieder von vorn), je mit `damage_percent` und der
## vollen Gestalt. Ohne Ziel in Reichweite warten sie weiter.
func release_stored(
	delta_ms: float,
	stats: EffectiveAbilityStats,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	var flights: Array[FireballFlight] = []
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.COLD_STORE:
		_stored = 0
		return flights
	_store_wait_ms -= delta_ms
	if _store_wait_ms > 0.0 or _stored == 0:
		return flights
	var targets := _nearest_first(origin, enemies, stats.range_px)
	if targets.is_empty():
		return flights
	_store_wait_ms = evolution.interval_ms
	var throw_stats := stats.with_damage_factor(evolution.get_damage_factor())
	for index in _stored:
		var target := targets[index % targets.size()]
		flights.append_array(
			FireballVolley.launch(throw_stats, origin.angle_to_point(target.position), origin, rng)
		)
	_stored = 0
	return flights


static func _nearest_first(
	origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> Array[TargetCandidate]:
	var reached: Array[TargetCandidate] = []
	for enemy in enemies:
		if origin.distance_to(enemy.position) <= range_px:
			reached.append(enemy)
	reached.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position)
	)
	return reached


## Feuerkranz: jede Kugel auf den Gegner, der ihr am nächsten ist; Eisspiegel: alle auf `aim`.
func _throw_from_orbs(
	stats: EffectiveAbilityStats,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	aim: TargetCandidate = null
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	var orb_stats := stats.with_damage_factor(evolution.get_damage_factor())
	var flights: Array[FireballFlight] = []
	for orb in get_orb_positions(player_position, evolution):
		var target := aim
		if target == null:
			target = Targeting.find_nearest_target(orb, enemies, stats.range_px)
		if target == null:
			continue
		flights.append_array(
			FireballVolley.launch(orb_stats, orb.angle_to_point(target.position), orb, rng)
		)
	return flights


func _throw_from_sky(
	stats: EffectiveAbilityStats,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	world: Rect2
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	_throw_count += 1
	if _throw_count % evolution.every_nth != 0:
		return []
	var target := (
		Targeting.find_coldest_in_radius(player_position, enemies, evolution.radius_px)
		if evolution.carrier == SpellEvolutionEffect.Carrier.ICE_RAIN
		else Targeting.find_strongest_in_radius(player_position, enemies, evolution.radius_px)
	)
	if target == null:
		return []
	var start := target.position + Vector2.UP * evolution.height_px
	if world.has_area():
		start.y = minf(maxf(start.y, world.position.y), target.position.y)
	return FireballVolley.launch(
		stats.with_damage_factor(evolution.get_damage_factor()), PI / 2.0, start, rng
	)
