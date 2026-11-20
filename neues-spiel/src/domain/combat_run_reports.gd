class_name CombatRunReports
extends RefCounted
## Was ein gebuchter Dungeon-Lauf oder Boss-Kampf für den Ergebnis-Bildschirm mitbringt: den Beitrag
## zum Talentbaum des Feuerballs und zum Charakter-Level, dazu den Einmal-Hinweis zur Beute (erstes
## Eisenerz, PRD_Beute_Fortschrittskette 6) und neu freigeschaltete Dungeons (PRD 13). Nach `create`
## nie verändert.

## Der Talentbaum des Feuerballs (`null` ohne Baum).
var mastery: MasteryRunReport
## Das Charakter-Level (`null` ohne Spiel).
var level_up: LevelUpReport
## Der Einmal-Hinweis zur Beute, leer ohne.
var loot_hint: String = ""
## Neu freigeschaltete Dungeons („Neuer Dungeon freigeschaltet: …“, PRD 13), leer ohne.
var unlock_hint: String = ""


static func create(
	mastery_report: MasteryRunReport,
	level_up_report: LevelUpReport,
	hint: String = "",
	unlock: String = ""
) -> CombatRunReports:
	var reports := CombatRunReports.new()
	reports.mastery = mastery_report
	reports.level_up = level_up_report
	reports.loot_hint = hint
	reports.unlock_hint = unlock
	return reports
