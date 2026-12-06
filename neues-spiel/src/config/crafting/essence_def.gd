class_name EssenceDef
extends Resource
## Eine Stufe der Essenzen (PRD Essenzen 2): wozu zwei von ihr zusammengeführt werden. Was sie beim
## Schmieden brachte (Qualität, Veredelung, Extra-Sockel), ist mit dem Item-Umbau entfallen (PRD
## Item-Affixe 5); Essenzen werden zum Rohstoff des Umschmiedens.

@export_group("Essenz")
## Item-ID der Essenz, ein Material (z. B. "essence_small").
@export var item_id: String = ""
## Item-ID der nächsten Stufe: Zwei dieser Essenzen werden zu einer davon. Leer = höchste Stufe, sie
## lässt sich nicht weiter zusammenführen.
@export var next_item_id: String = ""


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Items existieren, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	if next_item_id == item_id:
		problems.append("next_item_id darf nicht die Essenz selbst sein.")
	return problems
