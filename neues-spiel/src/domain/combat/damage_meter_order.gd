class_name DamageMeterOrder
extends RefCounted
## Die ruhige Reihenfolge des Live-Meters (PRD Damage-Meter A5): Zeilen springen nicht bei jeder
## Aktualisierung. Eine Zeile zieht an einer vor ihr erst vorbei, wenn ihre DPS seit Erhalt die der
## anderen um mehr als `hysteresis_percent` übertrifft; sonst bleibt die bisherige Reihenfolge.
## Neue Zeilen kommen hinten dazu und steigen nach derselben Regel auf, verschwundene fallen weg.
## Verglichen wird mit jeder Zeile davor, nicht nur mit dem Nachbarn: Keine Zeile steht unter einer,
## die sie um mehr als die Hysterese übertrifft (sonst drifteten knapp beieinander liegende Zeilen
## ab, und `max_rows` könnte eine starke Zeile verstecken).


## Die Zeilen `rows` (nach DPS sortiert, `DamageMeterTally.get_rows`) in einer Reihenfolge nahe
## `previous_ids` (die Zeilen-IDs der letzten Anzeige, oben zuerst).
static func stabilize(
	previous_ids: Array[StringName], rows: Array[DamageMeterRow], hysteresis_percent: float
) -> Array[DamageMeterRow]:
	var ordered: Array[DamageMeterRow] = []
	for owner_id in previous_ids:
		for row in rows:
			if row.owner_id == owner_id:
				ordered.append(row)
				break
	for row in rows:
		if not ordered.has(row):
			ordered.append(row)
	var factor := 1.0 + maxf(hysteresis_percent, 0.0) / 100.0
	for index in range(1, ordered.size()):
		var climber := ordered[index]
		for target in index:
			if climber.dps_since_gain > ordered[target].dps_since_gain * factor:
				ordered.remove_at(index)
				ordered.insert(target, climber)
				break
	return ordered
