class_name BossTierDef
extends Resource
## Eine Stufe eines Bosses (PRD Balancing-Leiter 7.1): welche Affixe auf ihr fest gelten. Leben,
## Schaden und Tempo wachsen zusätzlich über die Kurven der `BossTierConfig`. Ob die Affixe im Pool
## stehen, prüft `GameContent`.

@export_group("Affixe")
## IDs der Affixe dieser Stufe (Stufe 1 meist keine). Beispiel: ["armored", "furious"].
@export var affix_ids: PackedStringArray = PackedStringArray()


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[String, bool] = {}
	for affix_id in affix_ids:
		if affix_id.strip_edges().is_empty():
			problems.append("affix_ids enthält eine leere ID.")
		elif seen_ids.has(affix_id):
			problems.append('Affix "%s" steht doppelt auf der Stufe.' % affix_id)
		seen_ids[affix_id] = true
	return problems
