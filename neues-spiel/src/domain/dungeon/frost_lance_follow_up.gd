class_name FrostLanceFollowUp
extends RefCounted
## Talent Nachsetzen der Frostlanze (PRD Talentbäume der Zauber 7.1): Stirbt das erste Ziel einer
## Lanze kurz nach ihrem Treffer (durch was auch immer), wird die laufende Abklingzeit kürzer,
## einmal je Wurf. Die Geschosse melden die ersten Ziele (`note_first_target`), der Start-Zauber
## fragt je Bild (`advance`). Nur am Hauptzauber. Zustand eines Laufs.

var _watched: Array[Watched] = []
## Würfe, die ihre Verkürzung schon bekommen haben.
var _spent_casts: Dictionary[int, bool] = {}


class Watched:
	var target_id: String
	var cast_number: int
	var remaining_ms: float


## Das erste Ziel einer Lanze des Wurfs `cast_number`: Es wird `window_ms` lang beobachtet.
func note_first_target(target_id: String, cast_number: int, window_ms: float) -> void:
	if window_ms <= 0.0 or _spent_casts.has(cast_number):
		return
	var watched := Watched.new()
	watched.target_id = target_id
	watched.cast_number = cast_number
	watched.remaining_ms = window_ms
	_watched.append(watched)


## Ein Bild (das gedeckelte Delta) mit den lebenden Gegnern: Gibt zurück, ob ein beobachtetes Ziel
## gestorben ist (es fehlt unter den Gegnern) und sein Wurf die Verkürzung noch nicht hatte.
func advance(delta_ms: float, enemies: Array[TargetCandidate]) -> bool:
	if _watched.is_empty():
		return false
	var alive: Dictionary[String, bool] = {}
	for enemy in enemies:
		alive[enemy.id] = true
	var has_died := false
	var still_watched: Array[Watched] = []
	for watched in _watched:
		if _spent_casts.has(watched.cast_number):
			continue
		if not alive.has(watched.target_id):
			_spent_casts[watched.cast_number] = true
			has_died = true
			continue
		watched.remaining_ms -= delta_ms
		if watched.remaining_ms > 0.0:
			still_watched.append(watched)
	_watched = still_watched
	return has_died
