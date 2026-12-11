class_name RuneMineCarriers
extends RefCounted
## Die Träger der Entwicklungen der Runenmine (PRD Karten, Builds und Entwicklungen 9.4, Etappe
## B2): Runenträger (Golems laufen zur größten Gegnergruppe; jedes n-te Legen geschieht dort) und
## Minenteppich (Legen wird gesammelt; ist die Linie voll, liegen alle auf einmal in Laufrichtung,
## Sperrgürtel: zwei Linien links und rechts). Die Leichenrune legt `RuneMineStartSpell` selbst.
## Wo gelegt wird, entscheidet diese Klasse; die Minen legt der Zauber. Zustand eines Laufs.

## Umkreis einer Gegnergruppe (Runenträger): der Umkreis der Explosion; der Aufrufer setzt ihn.
var group_radius_px: float = 0.0

var _golems: Array[Vector2] = []
var _lay_count: int = 0
var _stored: int = 0
var _last_position: Vector2 = Vector2.INF
var _facing: Vector2 = Vector2.RIGHT


## Ein Bild: Die Golems laufen mit `speed_px` zur größten Gruppe (jeder zu einer eigenen, wenn es
## mehrere gibt); ohne Runenträger gibt es keine. Merkt die Laufrichtung der Figur (Minenteppich).
func advance(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	evolution: SpellEvolutionEffect
) -> void:
	if _last_position != Vector2.INF and not player_position.is_equal_approx(_last_position):
		_facing = (player_position - _last_position).normalized()
	_last_position = player_position
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.RUNE_GOLEM:
		_golems.clear()
		return
	while _golems.size() < evolution.count:
		_golems.append(player_position)
	var left: Array[TargetCandidate] = enemies.duplicate()
	for index in _golems.size():
		var goal := Targeting.find_crowd_center(left, group_radius_px)
		if goal == null:
			return
		_golems[index] = _golems[index].move_toward(
			goal.position, evolution.speed_px * delta_ms / 1000.0
		)
		left = left.filter(
			func(enemy: TargetCandidate) -> bool:
				return enemy.position.distance_to(goal.position) > group_radius_px
		)


## Wo das nächste eigene Legen geschieht: beim Runenträger jedes n-te an einem Golem (bei mehreren
## reihum), sonst an `player_position`.
func own_origin(player_position: Vector2, evolution: SpellEvolutionEffect) -> Vector2:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.RUNE_GOLEM:
		return player_position
	if _golems.is_empty():
		return player_position
	_lay_count += 1
	if _lay_count % evolution.every_nth != 0:
		return player_position
	var turn := floori(_lay_count / float(evolution.every_nth))
	return _golems[turn % _golems.size()]


## Minenteppich: Ist das Legen gesammelt worden (dann liegt jetzt keine Mine)? Gibt sonst `false`.
func store_lay(evolution: SpellEvolutionEffect) -> bool:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.MINE_CARPET:
		_stored = 0
		return false
	_stored += 1
	return true


## Minenteppich: Ist die Linie voll, die Orte aller Minen (je Linie `count`, im Abstand
## `radius_px` in Laufrichtung vor `player_position`; zwei Linien je `radius_px` links und rechts
## davon); sonst leer.
func take_carpet(player_position: Vector2, evolution: SpellEvolutionEffect) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	if evolution == null or _stored < evolution.count:
		return spots
	_stored = 0
	var side := _facing.orthogonal()
	var offsets: Array[float] = [0.0]
	if evolution.line_count > 1:
		offsets = [-evolution.radius_px, evolution.radius_px]
	for offset in offsets:
		for index in evolution.count:
			spots.append(
				player_position + _facing * evolution.radius_px * (index + 1) + side * offset
			)
	return spots


## Die Golems zum Zeigen.
func get_markers() -> Array[CarrierMarker]:
	var markers: Array[CarrierMarker] = []
	for golem in _golems:
		markers.append(CarrierMarker.create(golem, CarrierMarker.Kind.RUNE_GOLEM))
	return markers


## Die Golems gerade (zum Prüfen).
func get_golems() -> Array[Vector2]:
	return _golems
