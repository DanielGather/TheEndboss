class_name CombatRunReports
extends RefCounted
## Was ein gebuchter Dungeon-Lauf oder Boss-Kampf für den Ergebnis-Bildschirm mitbringt: den Beitrag
## zum Talentbaum des Feuerballs und den zu den Account-Meilensteinen. Nach `create` nie verändert.

## Der Talentbaum des Feuerballs (`null` ohne Baum).
var mastery: MasteryRunReport
## Die Account-Meilensteine (`null` ohne Spiel).
var milestones: MilestoneRunReport


static func create(
	mastery_report: MasteryRunReport, milestone_report: MilestoneRunReport
) -> CombatRunReports:
	var reports := CombatRunReports.new()
	reports.mastery = mastery_report
	reports.milestones = milestone_report
	return reports
