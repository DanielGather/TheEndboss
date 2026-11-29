class_name PowerBudget
extends RefCounted
## Das Budget je Quelle (PRD Balancing-Leiter 8): Keine Quelle darf bei der voll ausgebauten Figur
## mehr Anteil an der Stärke haben, als die `BalancingLadderConfig` erlaubt. Die Quellen
## sind Ausrüstung, Passivbaum (die vergebenen Knoten der Figur; früher die Meilensteine), Talente
## und seit dem 29.11.2026 Stab und Runen. Reine Funktionen (Regel 5).


## Die Probleme des Budgets, eins je Quelle über ihrem Anteil. Leere Liste = im Budget. Ohne
## Balancing-Daten oder ohne Budget-Figur leer (das meldet `GameContent.validate`).
static func check(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var breakdown := compute_budget_breakdown(content)
	if breakdown == null:
		return problems
	var source_names: Dictionary[PowerBreakdown.Source, String] = {
		PowerBreakdown.Source.GEAR: "Ausrüstung",
		PowerBreakdown.Source.PASSIVE_TREE: "Passivbaum",
		PowerBreakdown.Source.TALENTS: "Talente",
		PowerBreakdown.Source.STAFF_RUNES: "Stab und Runen",
	}
	for source in source_names:
		var share := breakdown.get_share(source)
		var max_share := content.balancing.get_max_share(source)
		if share > max_share:
			problems.append(
				(
					"%s geben %d %% der Stärke, Budget %d %%."
					% [source_names[source], roundi(share * 100.0), roundi(max_share * 100.0)]
				)
			)
	return problems


## Die Aufteilung der Budget-Figur; `null` ohne Balancing-Daten oder ohne Budget-Figur.
static func compute_budget_breakdown(content: GameContent) -> PowerBreakdown:
	if content.balancing == null:
		return null
	var figure := content.balancing.get_reference_character(content.balancing.budget_reference_name)
	if figure == null:
		return null
	return ReferenceCharacterCalc.compute_breakdown(figure, content)
