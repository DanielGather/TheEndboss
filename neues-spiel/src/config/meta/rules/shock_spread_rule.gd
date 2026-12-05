class_name ShockSpreadRule
extends PassiveRuleDef
## Kernregel Sturmfront (Sturmrufer, PRD Berufungen und Passivbaum 4.3): Wird ein Gegner durch einen
## Treffer geschockt, werden auch die nächsten Gegner im Umkreis geschockt, mit demselben Schock.
## Übergesprungener Schock springt nicht weiter. Gilt im Dungeon und im Boss-Kampf (dort zwischen
## den Zielen der Arena; mit dem Boss allein springt nichts).

@export_group("Überspringen")
## Auf so viele nächste Gegner springt der Schock. Beispiel: 2.
@export var target_count: int = 2
## Umkreis um den geschockten Gegner in Einheiten (der Kreis des Nachbarn zählt mit). Beispiel: 180.
@export var radius_px: float = 180.0


func validate() -> Array[String]:
	var problems: Array[String] = []
	if target_count < 1:
		problems.append("target_count muss mindestens 1 sein (ist %d)." % target_count)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	return problems
