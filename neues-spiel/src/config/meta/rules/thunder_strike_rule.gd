class_name ThunderStrikeRule
extends PassiveRuleDef
## Kernregel Donnerschlag (Sturmrufer, PRD Berufungen und Passivbaum 4.3): Jeder n-te Treffer ruft
## einen Blitzschlag auf das Ziel, der Blitzschaden im Umkreis macht (ein Anteil des Treffers).
## Gezählt werden Treffer mit Schaden, keine Takte (Brand, Pfützen, Felder) und keine Blitzschläge.
## Höchstens so viele Blitzschläge je Sekunde; ist die Grenze erreicht, wartet der fällige Schlag
## auf den nächsten Treffer. Gilt im Dungeon und im Boss-Kampf.

@export_group("Blitzschlag")
## Jeder so vielte Treffer ruft den Blitzschlag. Beispiel: 10.
@export var every_nth_hit: int = 10
## Schaden des Blitzschlags in Prozent des auslösenden Treffers. Beispiel: 150.
@export var damage_percent: float = 150.0
## Umkreis des Blitzschlags um das Ziel in Einheiten (der Kreis des Getroffenen zählt mit).
## Beispiel: 70.
@export var radius_px: float = 70.0
## Höchstens so viele Blitzschläge in einer Sekunde. Beispiel: 2.
@export var max_per_second: int = 2


func validate() -> Array[String]:
	var problems: Array[String] = []
	if every_nth_hit < 1:
		problems.append("every_nth_hit muss mindestens 1 sein (ist %d)." % every_nth_hit)
	if max_per_second < 1:
		problems.append("max_per_second muss mindestens 1 sein (ist %d)." % max_per_second)
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	return problems
