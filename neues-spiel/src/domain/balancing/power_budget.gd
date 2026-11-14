class_name PowerBudget
extends RefCounted
## Das Budget je Quelle (PRD Balancing-Leiter 8): Keine Quelle darf bei der voll ausgebauten Figur
## mehr Anteil am Zuwachs der Stärke haben, als die `BalancingLadderConfig` erlaubt. Die
## Meilenstein-Punkte der Figur werden dafür so verteilt, wie es am stärksten ist. Reine
## Funktionen (Regel 5).


## Die Probleme des Budgets, eins je Quelle über ihrem Anteil. Leere Liste = im Budget. Ohne
## Balancing-Daten oder ohne Budget-Figur leer (das meldet `GameContent.validate`).
static func check(content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var breakdown := compute_budget_breakdown(content)
	if breakdown == null:
		return problems
	var source_names: Dictionary[PowerBreakdown.Source, String] = {
		PowerBreakdown.Source.GEAR: "Ausrüstung",
		PowerBreakdown.Source.MILESTONES: "Meilensteine",
		PowerBreakdown.Source.TALENTS: "Talente",
	}
	for source in source_names:
		var share := breakdown.get_share(source)
		var max_share := content.balancing.get_max_share(source)
		if share > max_share:
			problems.append(
				(
					"%s geben %d %% des Zuwachses, Budget %d %%."
					% [source_names[source], roundi(share * 100.0), roundi(max_share * 100.0)]
				)
			)
	return problems


## Die Aufteilung der Budget-Figur mit der stärksten Verteilung ihrer Meilenstein-Punkte; `null`
## ohne Balancing-Daten oder ohne Budget-Figur.
static func compute_budget_breakdown(content: GameContent) -> PowerBreakdown:
	if content.balancing == null:
		return null
	var figure := content.balancing.get_reference_character(content.balancing.budget_reference_name)
	if figure == null:
		return null
	var strongest := figure.duplicate() as ReferenceCharacterDef
	strongest.milestone_points = find_strongest_milestone_split(figure, content)
	return ReferenceCharacterCalc.compute_breakdown(strongest, content)


## Verteilt die Meilenstein-Punkte der Figur so, dass ihre Stärke am größten wird: Punkt für Punkt
## auf den Bonus, der gerade am meisten bringt (bei Gleichstand der erste der Config). Alle
## Verteilungen durchzuprobieren wäre bei 39 Punkten auf 6 Boni zu viel (rund eine Million); Punkt
## für Punkt ist eine gute Näherung des Stärksten.
static func find_strongest_milestone_split(
	figure: ReferenceCharacterDef, content: GameContent
) -> Dictionary[Stats.StatKey, int]:
	var split: Dictionary[Stats.StatKey, int] = {}
	var trial := figure.duplicate() as ReferenceCharacterDef
	for _point in figure.get_milestone_point_total():
		var best_stat: Stats.StatKey = Stats.StatKey.MAX_HP
		var best_power := -1.0
		for bonus in content.meta_progression.bonus_pool.bonuses:
			var candidate := split.duplicate()
			candidate[bonus.stat] = candidate.get(bonus.stat, 0) + 1
			trial.milestone_points = candidate
			var power := _measure(trial, content)
			if power > best_power:
				best_power = power
				best_stat = bonus.stat
		split[best_stat] = split.get(best_stat, 0) + 1
	return split


static func _measure(figure: ReferenceCharacterDef, content: GameContent) -> float:
	return PlayerPower.measure_raw(
		ReferenceCharacterCalc.compute_stats(figure, content),
		content.dungeon.abilities.fireball,
		content.character_config,
		content.dungeon.power,
		ReferenceCharacterCalc.get_talent_nodes(figure, content)
	)
