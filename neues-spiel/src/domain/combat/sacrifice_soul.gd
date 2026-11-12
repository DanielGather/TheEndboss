class_name SacrificeSoul
extends RefCounted
## Eine Opferseele (PRD Boss3_Seelenhirte, Abschnitt 3.3): erst ein Portal am Rand (Vorwarnung,
## kein Ziel), dann eine Seele, die zum Boss fliegt (Ziel des Feuerballs). Zustand eines
## Echtzeit-Laufs; die `SacrificeSoulAbility` führt sie.

## Wo die Seele steht.
enum State {
	## Das Portal ist offen, die Seele noch nicht da.
	PORTAL,
	## Die Seele fliegt zum Boss.
	FLYING,
}

## Nummer der Seele (zugleich ihre Ziel-Nummer); die Szene ordnet damit Ansicht und Seele zu.
var id: int
var state: State = State.PORTAL
## Mitte des Portals bzw. der Seele (Arena-Einheiten).
var position: Vector2
var hp: float
var max_hp: float
## Wie lange das Portal noch offen ist, in Millisekunden.
var portal_remaining_ms: float


static func create(
	soul_id: int, soul_position: Vector2, soul_hp: float, portal_ms: float
) -> SacrificeSoul:
	assert(soul_hp > 0.0, "Eine Seele hat Leben: %f" % soul_hp)
	var soul := SacrificeSoul.new()
	soul.id = soul_id
	soul.position = soul_position
	soul.hp = soul_hp
	soul.max_hp = soul_hp
	soul.portal_remaining_ms = portal_ms
	return soul
