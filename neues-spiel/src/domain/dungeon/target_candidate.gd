class_name TargetCandidate
extends RefCounted
## Ein Gegner als möglicher Treffer einer Fähigkeit (`TargetCandidate` und `RadiusTargetCandidate`
## in targeting.ts in TheIdle, dort zwei Typen mit und ohne Radius): eine ID, die Mitte und der
## Radius des Gegners (0 für die Suche nach dem nächsten Ziel, die nur die Mitte misst). Nach
## `create` wird das Objekt nie verändert.

## ID des Gegners (die Szene ordnet damit Treffer und Gegner zu).
var id: String
## Mitte des Gegners in Welt-Einheiten.
var position: Vector2
## Radius der Hitbox des Gegners in Einheiten; zählt nur in `Targeting.find_enemies_in_radius`.
var radius: float
## Ist der Gegner gerade geschockt (Talent Leitfähig des Kettenblitzes)?
var is_shocked: bool = false
## Ist der Gegner gerade eingefroren (Talente der Frostlanze: Frostsaat, Eisgeburt)?
var is_frozen: bool = false
## Das Leben des Gegners (Himmelsfeuer zielt auf den mit dem meisten, PRD Karten 9.4);
## 0 = unbekannt.
var hp: float = 0.0
## Die Kälte des Gegners (Eisregen zielt auf den kältesten, PRD Karten 9.4); 0 = keine.
var cold: float = 0.0


static func create(
	target_id: String, target_position: Vector2, target_radius: float = 0.0, shocked: bool = false
) -> TargetCandidate:
	assert(target_radius >= 0.0, "Ein Ziel hat keinen negativen Radius: %f" % target_radius)
	var candidate := TargetCandidate.new()
	candidate.id = target_id
	candidate.position = target_position
	candidate.radius = target_radius
	candidate.is_shocked = shocked
	return candidate
