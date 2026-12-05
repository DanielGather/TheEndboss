class_name LifeToBarrierRule
extends PassiveRuleDef
## Schlüsselknoten Geisterhaut (PRD Berufungen und Passivbaum 5.2): Das maximale Leben ist fest
## klein; ein Anteil des Lebens, das die Figur sonst hätte, wird zu Barriere (zur eigenen dazu, sie
## lädt sich wie jede Barriere auf). Abzüge vom maximalen Leben (Blutpakt, Glaskanone,
## Schnellzauber) stecken schon in den Endwerten und verkleinern die Barriere. Kosten je Wurf
## (Aderlass) zahlt die Barriere; reicht sie nicht, fällt der Wurf aus. Regeneration und Lebensraub
## füllen nur das kleine Leben; Überfluss füllt weiter die Barriere.

@export_group("Leben")
## So viel maximales Leben bleibt der Figur. Beispiel: 1.
@export var remaining_max_hp: float = 1.0

@export_group("Barriere")
## So viel Prozent des Lebens, das die Figur sonst hätte, werden zu Barriere. Beispiel: 60.
@export var barrier_share_percent: float = 60.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("remaining_max_hp", remaining_max_hp)
	problems.append_array(
		ConfigChecks.find_positive_problems("barrier_share_percent", barrier_share_percent)
	)
	return problems
