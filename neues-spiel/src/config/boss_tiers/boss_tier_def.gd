class_name BossTierDef
extends Resource
## Eine Stufe eines Bosses (PRD Balancing-Leiter 7.1 und 7.3): welche Affixe auf ihr fest gelten
## und wie sie belohnt. Leben, Schaden und Tempo wachsen zusätzlich über die Kurven der
## `BossTierConfig`. Ob die Affixe im Pool stehen, prüft `GameContent`.

@export_group("Affixe")
## IDs der Affixe dieser Stufe (Stufe 1 meist keine). Beispiel: ["armored", "furious"].
@export var affix_ids: PackedStringArray = PackedStringArray()

@export_group("Belohnung")
## So viele Karten mehr stehen nach dem Sieg in der Beute-Auswahl (mindestens 0). Beispiel: 1.
@export var extra_offered_items: int = 0
## In dieser Qualität kommt das gewählte Beuteteil (Normal = wie bisher). Beispiel: Gut.
@export var loot_quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL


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
	if extra_offered_items < 0:
		problems.append(
			"extra_offered_items muss mindestens 0 sein (ist %d)." % extra_offered_items
		)
	return problems
