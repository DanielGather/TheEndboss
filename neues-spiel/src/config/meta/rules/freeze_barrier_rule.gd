class_name FreezeBarrierRule
extends PassiveRuleDef
## Kernregel Eispanzer des Frostwebers (PRD Zauber, Auslöser, Runenwörter 4.8): Jeder Gegner, den
## die Figur einfriert, füllt einen Anteil ihrer vollen Barriere, höchstens so oft je Sekunde
## (`IceArmor`). Im Boss-Kampf: Wird ein Ziel spröde, füllt das einen größeren Anteil. Ohne
## Barriere füllt es nichts.

@export_group("Dungeon")
## So viel Prozent der vollen Barriere füllt jedes Einfrieren (über 0). Beispiel: 5.
@export var barrier_percent: float = 5.0
## Höchstens so oft je Sekunde (mindestens 1). Beispiel: 4.
@export var max_per_second: int = 4

@export_group("Boss-Kampf")
## So viel Prozent der vollen Barriere füllt es, wenn ein Ziel spröde wird (über 0). Beispiel: 30.
@export var brittle_barrier_percent: float = 30.0


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("barrier_percent", barrier_percent)
	problems.append_array(
		ConfigChecks.find_positive_problems("brittle_barrier_percent", brittle_barrier_percent)
	)
	if max_per_second < 1:
		problems.append("max_per_second muss mindestens 1 sein (ist %d)." % max_per_second)
	return problems
