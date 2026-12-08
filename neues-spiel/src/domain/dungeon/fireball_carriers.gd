class_name FireballCarriers
extends RefCounted
## Die Träger des Feuerballs (PRD Karten, Builds und Entwicklungen 9.4): Feuerkranz (Glutkugeln
## kreisen um dich und werfen bei jedem Wurf mit) und Himmelsfeuer (jeder n-te Wurf fällt
## zusätzlich von oben auf den Gegner mit dem meisten Leben). Salvenfeuer ist ein Rhythmus und
## steckt in der Abklingzeit (`AbilityStats`, `CastPattern`). Jeder Träger-Wurf ist eine Salve
## mit der vollen Gestalt der Talente (`FireballVolley.launch` mit denselben Werten), nur Ort,
## Richtung und Schaden sind anders. Er zählt nicht als eigener Wurf: kein Blinkfeuer, keine
## Relikt- oder Kunstwerk-Schüsse. Zustand eines Laufs.

var _orb_angle_rad: float = 0.0
var _throw_count: int = 0


## Dreht die Glutkugeln des Feuerkranzes weiter.
func advance(delta_ms: float, evolution: SpellEvolutionEffect) -> void:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.FIRE_RING:
		return
	_orb_angle_rad = wrapf(
		_orb_angle_rad + deg_to_rad(evolution.turn_deg_per_s) * delta_ms / 1000.0, 0.0, TAU
	)


## Die Orte der Glutkugeln um `center` (leer ohne Feuerkranz), gleichmäßig im Kreis verteilt.
func get_orb_positions(center: Vector2, evolution: SpellEvolutionEffect) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.FIRE_RING:
		return positions
	for orb_index in evolution.count:
		var angle := _orb_angle_rad + TAU * orb_index / evolution.count
		positions.append(center + Vector2.from_angle(angle) * evolution.radius_px)
	return positions


## Die Würfe der Träger zu einem eigenen Wurf der Figur bei `player_position`. `stats` sind die
## Werte dieses Wurfs (mit der Entwicklung in `spell_evolution`). `world` ist der Spielbereich
## (leer = ohne Grenze): Das Himmelsfeuer startet nie über seinem oberen Rand. Jeder Feuerball
## trägt `is_carrier`.
func on_throw(
	stats: EffectiveAbilityStats,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	world: Rect2 = Rect2()
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	var flights: Array[FireballFlight] = []
	if evolution == null:
		return flights
	match evolution.carrier:
		SpellEvolutionEffect.Carrier.FIRE_RING:
			flights = _throw_from_orbs(stats, player_position, enemies, rng)
		SpellEvolutionEffect.Carrier.SKY_FIRE:
			flights = _throw_from_sky(stats, player_position, enemies, rng, world)
	for flight in flights:
		flight.is_carrier = true
	return flights


func _throw_from_orbs(
	stats: EffectiveAbilityStats,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var evolution := stats.spell_evolution
	var orb_stats := stats.with_damage_factor(evolution.get_damage_factor())
	var flights: Array[FireballFlight] = []
	for orb in get_orb_positions(player_position, evolution):
		var target := Targeting.find_nearest_target(orb, enemies, stats.range_px)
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
	var target := Targeting.find_strongest_in_radius(player_position, enemies, evolution.radius_px)
	if target == null:
		return []
	var start := target.position + Vector2.UP * evolution.height_px
	if world.has_area():
		start.y = minf(maxf(start.y, world.position.y), target.position.y)
	return FireballVolley.launch(
		stats.with_damage_factor(evolution.get_damage_factor()), PI / 2.0, start, rng
	)
