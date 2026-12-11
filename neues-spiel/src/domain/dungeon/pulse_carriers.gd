class_name PulseCarriers
extends RefCounted
## Die Träger der Entwicklungen des Pulsschlags (PRD Karten, Builds und Entwicklungen 9.4, Etappe
## B2): Pulssteine pulsen bei jedem Wurf mit, Schrittpuls macht die Abklingzeit beim Laufen frei,
## Fernpuls verlegt jeden n-ten Wurf an die größte Gegnergruppe (Pulsregen: ein Träger dort
## zusätzlich). Wer pulst, entscheidet die Klasse; den Puls selbst macht `PulseStartSpell` mit der
## vollen Gestalt. Träger-Pulse zählen nicht als eigener Wurf. Zustand eines Laufs.

## Umkreis einer Gegnergruppe (Fernpuls, Pulsregen): der Radius des Pulses; der Aufrufer setzt ihn.
var group_radius_px: float = 0.0

var _stones: Array[Vector2] = []
var _stone_wait_ms: float = 0.0
var _walked_px: float = 0.0
var _last_position: Vector2 = Vector2.INF
var _throw_count: int = 0


## Ein Bild: Pulssteine kommen im Takt an die Stelle der Figur (der älteste über der Höchstzahl
## verschwindet); ohne Pulsstein gibt es keine. Gibt beim Schrittpuls zurück, wie oft die Figur
## seit dem letzten Bild die Schrittweite voll gelaufen ist.
func advance(delta_ms: float, player_position: Vector2, evolution: SpellEvolutionEffect) -> int:
	var walked := (
		0.0 if _last_position == Vector2.INF else _last_position.distance_to(player_position)
	)
	_last_position = player_position
	if evolution == null:
		_stones.clear()
		return 0
	if evolution.carrier == SpellEvolutionEffect.Carrier.PULSE_STONE:
		_place_stones(delta_ms, player_position, evolution)
	else:
		_stones.clear()
	if evolution.carrier != SpellEvolutionEffect.Carrier.STEP_PULSE:
		return 0
	_walked_px += walked
	var steps := floori(_walked_px / evolution.step_px)
	_walked_px -= steps * evolution.step_px
	return steps


## Die liegenden Pulssteine, der älteste zuerst.
func get_stones() -> Array[Vector2]:
	return _stones


## Wo der eigene Wurf pulst: bei Fernpuls jeder n-te an der Mitte der größten Gegnergruppe im
## Umkreis (ohne Gruppe bei der Figur), sonst bei der Figur. Einmal je eigenem Wurf.
func own_origin(
	player_position: Vector2, enemies: Array[TargetCandidate], evolution: SpellEvolutionEffect
) -> Vector2:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.FAR_PULSE:
		return player_position
	if evolution.keeps_own_throw:
		return player_position
	_throw_count += 1
	if _throw_count % evolution.every_nth != 0:
		return player_position
	var crowd := _find_crowd(player_position, enemies, evolution.radius_px)
	return crowd.position if crowd != null else player_position


## Die Träger-Pulse zu einem eigenen Wurf: je Pulsstein einer (Steinkreis: mehr, wenn die Figur in
## ihrem Kreis steht), bei Pulsregen einer an der größten Gruppe.
func on_throw(
	player_position: Vector2, enemies: Array[TargetCandidate], evolution: SpellEvolutionEffect
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	if evolution == null:
		return strikes
	if evolution.carrier == SpellEvolutionEffect.Carrier.PULSE_STONE:
		var factor := evolution.get_damage_factor()
		if evolution.inside_damage_percent > 0.0 and is_inside_stones(player_position):
			factor = evolution.inside_damage_percent / 100.0
		for stone in _stones:
			strikes.append(ChainCarriers.CarrierStrike.create(stone, "", factor))
	if evolution.carrier == SpellEvolutionEffect.Carrier.FAR_PULSE and evolution.keeps_own_throw:
		var crowd := _find_crowd(player_position, enemies, evolution.radius_px)
		if crowd != null:
			strikes.append(
				ChainCarriers.CarrierStrike.create(
					crowd.position, "", evolution.get_damage_factor()
				)
			)
	return strikes


## Steht die Figur im Kreis der Steine (mindestens drei, näher an ihrer Mitte als die Steine im
## Schnitt)?
func is_inside_stones(player_position: Vector2) -> bool:
	if _stones.size() < 3:
		return false
	var center := Vector2.ZERO
	for stone in _stones:
		center += stone
	center /= _stones.size()
	var spread := 0.0
	for stone in _stones:
		spread += stone.distance_to(center)
	return player_position.distance_to(center) <= spread / _stones.size()


## Wo ein Träger-Puls gerade gelten soll, damit der Pulsschlag auch ohne Gegner bei der Figur
## auslöst: die Steine und bei Fern- oder Pulsregen die größte Gruppe.
func get_reach_origins(
	player_position: Vector2, enemies: Array[TargetCandidate], evolution: SpellEvolutionEffect
) -> Array[Vector2]:
	var origins: Array[Vector2] = _stones.duplicate()
	if evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.FAR_PULSE:
		var crowd := _find_crowd(player_position, enemies, evolution.radius_px)
		if crowd != null:
			origins.append(crowd.position)
	return origins


## Die Steine zum Zeigen.
func get_markers() -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	for stone in _stones:
		markers.append(CarrierMarker.create(stone, CarrierMarker.Kind.PULSE_STONE))
	return markers


func _place_stones(
	delta_ms: float, player_position: Vector2, evolution: SpellEvolutionEffect
) -> void:
	_stone_wait_ms -= delta_ms
	if _stone_wait_ms > 0.0:
		return
	_stone_wait_ms = evolution.interval_ms
	_stones.append(player_position)
	while _stones.size() > evolution.count:
		_stones.remove_at(0)


## Die Mitte der größten Gruppe unter den Gegnern im Umkreis `radius_px` um die Figur.
func _find_crowd(
	player_position: Vector2, enemies: Array[TargetCandidate], radius_px: float
) -> TargetCandidate:
	var near: Array[TargetCandidate] = []
	for enemy in enemies:
		if player_position.distance_to(enemy.position) <= radius_px:
			near.append(enemy)
	return Targeting.find_crowd_center(near, group_radius_px)
