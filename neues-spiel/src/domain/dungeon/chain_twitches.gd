class_name ChainTwitches
extends RefCounted
## Treffer des Kettenblitzes, die später landen (PRD Talentbäume der Zauber 5): die Nachzuckungen
## (Talent Nachzucken: jeder getroffene Gegner nimmt nach einer Zeit noch einmal einen Teil des
## Treffers, als Takt `AbilityHit.is_burn`) und die Sprünge des Wanderfunkens. Der Treffer ist schon
## fertig (Element, Quelle) und wartet hier, bis seine Zeit um ist; lebt sein Gegner dann nicht
## mehr, entfällt er. Zustand eines Laufs.

var _hits: Array[AbilityHit] = []
var _remaining_ms: Array[float] = []


## Wartet `delay_ms`, dann kommt `hit`.
func add(hit: AbilityHit, delay_ms: float) -> void:
	_hits.append(hit)
	_remaining_ms.append(delay_ms)


## Ein Bild (`delta_ms`): Gibt die fälligen Treffer zurück, deren Gegner noch unter `enemies` ist.
func advance(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var due: Array[AbilityHit] = []
	if _hits.is_empty():
		return due
	var alive_ids: Dictionary[String, bool] = {}
	for enemy in enemies:
		alive_ids[enemy.id] = true
	var waiting_hits: Array[AbilityHit] = []
	var waiting_ms: Array[float] = []
	for index in _hits.size():
		var left_ms := _remaining_ms[index] - delta_ms
		if left_ms > 0.0:
			waiting_hits.append(_hits[index])
			waiting_ms.append(left_ms)
		elif alive_ids.has(_hits[index].target_id):
			due.append(_hits[index])
	_hits = waiting_hits
	_remaining_ms = waiting_ms
	return due
