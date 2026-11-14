class_name MilestoneRunReport
extends RefCounted
## Was ein Lauf oder Kampf zu den Account-Meilensteinen beigetragen hat (PRD Account-Meilensteine
## 6.2), für den Ergebnis-Bildschirm: wie viele Meilensteine dabei erreicht wurden, der höchste
## davon, die Punkte dafür und wie viele Punkte jetzt frei sind. Nach `create` nie verändert.

## Wie viele Meilensteine in diesem Lauf erreicht wurden (0 = keiner).
var milestones_reached: int
## Die Kill-Schwelle des höchsten davon (0 ohne).
var highest_reached_kills: int
## Die Punkte dieser Meilensteine.
var points_gained: int
## Die freien Punkte nach dem Lauf.
var available_points: int


## Der Bericht aus den Gesamt-Kills vor und nach dem Buchen.
static func create(
	config: MilestoneConfig, kills_before: int, kills_after: int, available: int
) -> MilestoneRunReport:
	var report := MilestoneRunReport.new()
	var reached_before := MilestoneCalc.reached_count(kills_before, config)
	var reached_after := MilestoneCalc.reached_count(kills_after, config)
	report.milestones_reached = maxi(0, reached_after - reached_before)
	report.points_gained = (
		MilestoneCalc.points_earned(kills_after, config)
		- MilestoneCalc.points_earned(kills_before, config)
	)
	report.highest_reached_kills = (
		config.milestones[reached_after - 1].required_kills if report.milestones_reached > 0 else 0
	)
	report.available_points = available
	return report


## Wurde in diesem Lauf ein Meilenstein erreicht?
func has_new_milestone() -> bool:
	return milestones_reached > 0
