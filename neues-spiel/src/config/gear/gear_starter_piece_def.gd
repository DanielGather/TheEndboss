class_name GearStarterPieceDef
extends Resource
## Eines der sicheren Start-Teile einer neuen Figur (PRD Item-Affixe 4.6, Daniel am 06.12.2026): Die
## ersten Gegner, die sie tötet, lassen je eines fallen, in Qualität Normal, alles im schlechtesten
## Tier, ohne Sockel. Der Grundwert steht fest, die zwei Affixe sind zufällig.

## Die ID des Rüstungs- oder Schmuckteils. Pflicht.
@export var item_id: String = ""
## Der Grundwert des Teils: ein Affix aus den Grundwerten seiner Item-Art. Pflicht.
@export var base_affix_id: StringName = &""


func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id darf nicht leer sein.")
	if base_affix_id == &"":
		problems.append("base_affix_id darf nicht leer sein.")
	return problems
