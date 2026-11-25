class_name EncyclopediaButtonConfig
extends Resource
## Text und Symbol aller Knöpfe „Mehr in der Enzyklopädie“ (`EncyclopediaButton`).

## Beschriftung.
@export var text: String = "Mehr in der Enzyklopädie"
## Symbol vor der Beschriftung.
@export var icon: Texture2D


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if text.is_empty():
		problems.append("text fehlt.")
	if icon == null:
		problems.append("icon fehlt.")
	return problems
