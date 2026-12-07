class_name ReforgeOriginIngotDef
extends Resource
## Welche Barren das Neu würfeln eines Stücks dieser Herkunft kostet (PRD Item-Umschmieden 4.3):
## Kupfer für Krypta und Warlock, Eisen für Friedhof und Deathknight.

## Die Herkunft des Stücks: die ID des Dungeons oder des Bosses (`ItemAffixes.origin_id`). Pflicht.
@export var origin_id: String = ""
## Item-ID der Barren, die ein Wurf kostet (z. B. "ingot_copper"). Pflicht; ob es ein Material
## ist, prüft `ReforgeContentCheck`.
@export var ingot_item_id: String = ""


func validate() -> Array[String]:
	var problems: Array[String] = []
	if origin_id.strip_edges().is_empty():
		problems.append("origin_id darf nicht leer sein.")
	if ingot_item_id.strip_edges().is_empty():
		problems.append("ingot_item_id darf nicht leer sein.")
	return problems
