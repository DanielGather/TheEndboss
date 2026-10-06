class_name HazardZone
extends RefCounted
## Eine angekündigte Gefahrenzone am Boden (`HazardZone` in bossPhase.types.ts, `tickHazardZones`
## und `isPointInZone` in bossPhase.utils.ts in TheIdle, z. B. die Feuersäulen des Warlock): erst
## ein kurzes Warnfenster ohne Schaden, dann Schaden, solange sie aktiv ist, dann ist sie weg.
## Allgemein genug für die Bodengefahren späterer Bosse und für die Meteore des Dungeons
## (`MeteorStrike` und `tickMeteorStrikes` in meteorStrike.ts: dieselbe Zustandsmaschine, siehe
## `tests/domain/dungeon/test_meteor_strike.gd`).
##
## Ein Wertobjekt: Nach `create` ändert niemand ein Feld; eine Änderung (die Zeit läuft, die Figur
## wurde getroffen) ist eine neue Zone, damit sich ein Test oder eine Anzeige auf eine Zone
## verlassen kann.

## Wo in der Entwicklung einer Zone sie steht.
enum State {
	## Angekündigt, ohne Schaden.
	WARNING,
	## Macht Schaden.
	ACTIVE,
}

## Eindeutige Nummer; die Anzeige ordnet damit Zone und Bild zu.
var id: int
## Mittelpunkt in Arena-Einheiten.
var position: Vector2
## Radius der kreisförmigen Zone (die Säulen des Warlock prüfen stattdessen ihre Ellipse).
var radius: float
var state: State
## Wie lange der Zustand noch dauert, in Millisekunden.
var remaining_ms: float
## Wie lange die Zone aktiv ist, in Millisekunden: So viel läuft nach der Warnung.
var active_duration_ms: float
## Hat die Zone schon getroffen (die Figur, im Dungeon die Gegner)? Sie trifft höchstens einmal.
var has_hit: bool


static func create(
	zone_id: int,
	zone_position: Vector2,
	zone_radius: float,
	zone_state: State,
	zone_remaining_ms: float,
	zone_active_duration_ms: float,
	zone_has_hit: bool
) -> HazardZone:
	assert(zone_radius > 0.0, "Der Radius der Zone ist positiv: %f" % zone_radius)
	assert(zone_remaining_ms > 0.0, "Die Zone hat noch Zeit: %f" % zone_remaining_ms)
	assert(zone_active_duration_ms > 0.0, "Die Aktivzeit ist positiv: %f" % zone_active_duration_ms)
	var zone := HazardZone.new()
	zone.id = zone_id
	zone.position = zone_position
	zone.radius = zone_radius
	zone.state = zone_state
	zone.remaining_ms = zone_remaining_ms
	zone.active_duration_ms = zone_active_duration_ms
	zone.has_hit = zone_has_hit
	return zone


## Eine neue Zone beginnt immer mit der Warnung.
static func create_warning(
	zone_id: int,
	zone_position: Vector2,
	zone_radius: float,
	warning_duration_ms: float,
	zone_active_duration_ms: float
) -> HazardZone:
	return create(
		zone_id,
		zone_position,
		zone_radius,
		State.WARNING,
		warning_duration_ms,
		zone_active_duration_ms,
		false
	)


## Lässt `delta_ms` Millisekunden vergehen (`tickHazardZones`): Die Warnung wird aktiv mit der
## vollen Aktivzeit (ein Überschuss des Schritts wird nicht angerechnet), eine abgelaufene aktive
## Zone fällt weg. Die Reihenfolge bleibt, die übergebenen Zonen bleiben unverändert.
static func tick_all(zones: Array[HazardZone], delta_ms: float) -> Array[HazardZone]:
	var remaining_zones: Array[HazardZone] = []
	for zone in zones:
		var ticked_zone := zone._ticked(delta_ms)
		if ticked_zone != null:
			remaining_zones.append(ticked_zone)
	return remaining_zones


## Dieselbe Zone, aber sie hat getroffen.
func with_hit() -> HazardZone:
	return create(id, position, radius, state, remaining_ms, active_duration_ms, true)


## Liegt der Punkt in der Kreiszone (`isPointInZone`, Rand zählt)?
func contains_point(point: Vector2) -> bool:
	return position.distance_to(point) <= radius


## Die Zone nach `delta_ms`, oder `null`, wenn sie zu Ende ist.
func _ticked(delta_ms: float) -> HazardZone:
	var time_left_ms := remaining_ms - delta_ms
	if time_left_ms > 0.0:
		return create(id, position, radius, state, time_left_ms, active_duration_ms, has_hit)
	if state == State.WARNING:
		return create(
			id, position, radius, State.ACTIVE, active_duration_ms, active_duration_ms, has_hit
		)
	return null
