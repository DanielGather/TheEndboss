class_name CombatRunReports
extends RefCounted
## Was ein gebuchter Dungeon-Lauf oder Boss-Kampf für den Ergebnis-Bildschirm mitbringt: den Beitrag
## zum Talentbaum des Feuerballs und zum Charakter-Level. Nach `create` nie verändert.

## Der Talentbaum des Feuerballs (`null` ohne Baum).
var mastery: MasteryRunReport
## Das Charakter-Level (`null` ohne Spiel).
var level_up: LevelUpReport


static func create(
	mastery_report: MasteryRunReport, level_up_report: LevelUpReport
) -> CombatRunReports:
	var reports := CombatRunReports.new()
	reports.mastery = mastery_report
	reports.level_up = level_up_report
	return reports
