class_name HitPush
extends RefCounted
## Rückstoß für Treffer einer Fläche (Druckwelle der Feuerwelle, PRD Fähigkeiten-Wandlung 4.2):
## Jeder getroffene Gegner wird von der Mitte weggestoßen. Reine Rechnung (Regel 5).


## Setzt `push` jedes Treffers: `distance_px` weg von `center`; steht ein Gegner genau in der
## Mitte, nach rechts. Treffer ohne passenden Gegner in `enemies` bleiben ohne Rückstoß.
static func push_away(
	hits: Array[AbilityHit], enemies: Array[TargetCandidate], center: Vector2, distance_px: float
) -> void:
	var positions: Dictionary[String, Vector2] = {}
	for enemy in enemies:
		positions[enemy.id] = enemy.position
	for hit in hits:
		if not positions.has(hit.target_id):
			continue
		var away := positions[hit.target_id] - center
		var direction := Vector2.RIGHT if away.is_zero_approx() else away.normalized()
		hit.push = direction * distance_px
