class_name MasteryGlyphLayout
extends Resource
## Die Optik eines Talentbaums als Glyphe (PRD Feuerball-Talentbaum 8.2): wo jeder Knoten sitzt,
## frei im Inspector verschiebbar. Die Positionen sind Anteile der Fläche der Glyphe (0 bis 1),
## damit sie mit dem Fenster mitwächst. Linien laufen von jedem Knoten eines Rangs zu jedem des
## nächsten.

## Position je Rang und Option, als Anteil der Glyphe: `positions[2][1]` = Rang 3, Option B. Je Rang
## so viele Einträge wie Optionen. Beispiel: Vector2(0.5, 0.9) = mittig, unten.
@export var positions: Array[PackedVector2Array] = []
## Hintergrundbild der Glyphe (z. B. eine Flammenform); leer = nur Linien und Kreise.
@export var background_texture: Texture2D


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Zahl der Positionen zu den Rängen
## passt, prüft der Baum (`AbilityMasteryTreeDef`).
func validate() -> Array[String]:
	var problems: Array[String] = []
	for rank_index in positions.size():
		for option_index in positions[rank_index].size():
			var position := positions[rank_index][option_index]
			var is_inside := (
				position.x >= 0.0 and position.x <= 1.0 and position.y >= 0.0 and position.y <= 1.0
			)
			if not is_inside:
				problems.append(
					(
						"positions[%d][%d] muss zwischen (0, 0) und (1, 1) liegen."
						% [rank_index, option_index]
					)
				)
	return problems
