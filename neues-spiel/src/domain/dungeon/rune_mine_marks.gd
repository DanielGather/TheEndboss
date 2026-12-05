class_name RuneMineMarks
extends RefCounted
## Was die Talente der Runenmine an Gegnern tun, ohne Schaden zu machen (PRD Talentbäume der Zauber
## 7.4): Lockrune (Laufziel zur nächsten scharfen Mine), Pechfalle (langsamer um tickende
## Zeitbomben) und Glyphenbann (festgehalten im Inneren eines ganzen Rings). Je Gegner und Bild
## höchstens ein Treffer ohne Schaden und ohne Element; er zählt als Nebentakt (`is_minor_tick`) für
## nichts. Dazu die Ringe des Glyphenkreises. Zustand eines Laufs.


## Ein gelegter Ring des Glyphenkreises.
class Ring:
	var id: int
	var center: Vector2
	var age_ms: float = 0.0


var _rings: Array[Ring] = []
var _next_ring_id: int = 1


## Merkt einen Ring um `center` vor; gibt seine Nummer für die kleinen Minen zurück.
func add_ring(center: Vector2) -> int:
	var ring := Ring.new()
	ring.id = _next_ring_id
	ring.center = center
	_next_ring_id += 1
	_rings.append(ring)
	return ring.id


## Wie viele Ringe gerade bannen (ganz und jung genug).
func get_ring_count() -> int:
	return _rings.size()


## Die Mitten der Ringe (für die Anzeige des Glyphenbanns).
func get_ring_centers() -> PackedVector2Array:
	var centers := PackedVector2Array()
	for ring in _rings:
		centers.append(ring.center)
	return centers


## Ein Bild: Ringe altern und brechen; je Gegner der Treffer ohne Schaden, wenn ihn etwas lockt,
## bremst oder hält. `arm_ms`: so lange nach dem Legen ist eine Mine scharf.
func hits_for(
	delta_ms: float,
	mines: Array[RuneMine],
	enemies: Array[TargetCandidate],
	talents: RuneMineTalents,
	arm_ms: float
) -> Array[AbilityHit]:
	_advance_rings(delta_ms, mines, talents)
	var hits: Array[AbilityHit] = []
	for enemy in enemies:
		var hit := _mark_for(enemy, mines, talents, arm_ms)
		if hit != null:
			hits.append(hit)
	return hits


func _mark_for(
	enemy: TargetCandidate, mines: Array[RuneMine], talents: RuneMineTalents, arm_ms: float
) -> AbilityHit:
	var hit := AbilityHit.create(enemy.id, 0.0)
	hit.is_minor_tick = true
	var lure := _find_lure(enemy, mines, talents, arm_ms)
	if lure != null:
		hit.lure_to = lure.position
		hit.lure_ms = talents.lure_memory_ms
	if _is_in_tar(enemy, mines, talents):
		hit.slow_percent = talents.tar_slow_percent
		hit.slow_ms = talents.tar_memory_ms
	if talents.ban_max_ms > 0.0 and _is_banned(enemy, talents):
		hit.hold_ms = talents.ban_step_ms
	if hit.lure_ms <= 0.0 and hit.slow_ms <= 0.0 and hit.hold_ms <= 0.0:
		return null
	return hit


## Lockrune: die nächste scharfe Mine im Umkreis um den Gegner; `null` = keine.
static func _find_lure(
	enemy: TargetCandidate, mines: Array[RuneMine], talents: RuneMineTalents, arm_ms: float
) -> RuneMine:
	if talents.lure_radius_px <= 0.0:
		return null
	var nearest: RuneMine = null
	var nearest_distance := talents.lure_radius_px
	for mine in mines:
		var distance := mine.position.distance_to(enemy.position)
		if mine.is_armed(arm_ms) and distance <= nearest_distance:
			nearest = mine
			nearest_distance = distance
	return nearest


## Pechfalle: Ragt der Gegner in den Umkreis einer tickenden Zeitbombe?
static func _is_in_tar(
	enemy: TargetCandidate, mines: Array[RuneMine], talents: RuneMineTalents
) -> bool:
	if talents.form != RuneMineTalents.Form.TIME_BOMB or talents.tar_slow_percent <= 0.0:
		return false
	for mine in mines:
		if PulseWave.get_gap(mine.position, enemy.position, enemy.radius) <= mine.radius_px:
			return true
	return false


## Glyphenbann: Steht der Gegner im Inneren eines ganzen Rings?
func _is_banned(enemy: TargetCandidate, talents: RuneMineTalents) -> bool:
	for ring in _rings:
		if ring.center.distance_to(enemy.position) <= talents.ring_distance_px:
			return true
	return false


## Ringe altern; einer, dessen kleine Minen nicht mehr alle liegen oder dessen Bann abgelaufen ist,
## bannt nicht mehr.
func _advance_rings(delta_ms: float, mines: Array[RuneMine], talents: RuneMineTalents) -> void:
	var lying: Dictionary[int, int] = {}
	for mine in mines:
		if mine.talent_state != null and mine.talent_state.ring_id > 0:
			lying[mine.talent_state.ring_id] = lying.get(mine.talent_state.ring_id, 0) + 1
	var kept: Array[Ring] = []
	for ring in _rings:
		ring.age_ms += delta_ms
		if ring.age_ms < talents.ban_max_ms and lying.get(ring.id, 0) >= talents.ring_count:
			kept.append(ring)
	_rings = kept
