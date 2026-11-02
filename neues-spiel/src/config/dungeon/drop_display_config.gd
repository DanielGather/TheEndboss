class_name DropDisplayConfig
extends Resource
## Wie die Info-Box die Beute zeigt (`DropDisplayConfig` in PRD Fähigkeiten-Upgrades 11.3): ab
## welcher Chance ein Drop "häufig" oder "gelegentlich" heißt, ob zusätzlich die Prozentzahl steht
## und ob gleiche Items mehrerer Gegner zu einer Zeile zusammengefasst werden. Die Drops selbst
## stehen bei den Gegnern (`EnemyDef.drops`), hier nur die Anzeige.

@export_group("Häufigkeit")
## Ab dieser Chance (0 bis 1) gilt ein Drop als "häufig". Beispiel: 0,2 = 20 %.
@export_range(0.0, 1.0, 0.01) var common_from: float = 0.2
## Ab dieser Chance (0 bis 1) als "gelegentlich", darunter "selten". Beispiel: 0,05 = 5 %.
@export_range(0.0, 1.0, 0.01) var uncommon_from: float = 0.05

@export_group("Darstellung")
## Zusätzlich die gerundete Prozentzahl anzeigen?
@export var show_percent: bool = true
## Gleiche Items mehrerer Gegner zu einer Zeile zusammenfassen?
@export var merge_same_items: bool = true


## Die Häufigkeit zu dieser Chance (0 bis 1).
func get_frequency(chance: float) -> DropFrequency.Frequency:
	if chance >= common_from:
		return DropFrequency.Frequency.COMMON
	if chance >= uncommon_from:
		return DropFrequency.Frequency.UNCOMMON
	return DropFrequency.Frequency.RARE


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_range_problems("common_from", common_from, 0.0, 1.0))
	problems.append_array(
		ConfigChecks.find_range_problems("uncommon_from", uncommon_from, 0.0, 1.0)
	)
	if uncommon_from > common_from:
		problems.append("uncommon_from darf nicht über common_from liegen.")
	return problems
