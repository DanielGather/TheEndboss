class_name BurningDeathExplosionRule
extends PassiveRuleDef
## Kernregel Feuertod (Pyromant, PRD Berufungen und Passivbaum 4.2): Brennende Gegner explodieren
## beim Tod und machen Feuerschaden im Umkreis; die Explosion ist ein Feuer-Treffer und setzt
## Getroffene in Brand. Im Dungeon ist der Schaden ein Anteil des maximalen Lebens des Toten. Im
## Boss-Kampf kennt die Arena das Leben der Diener nicht: Dort explodiert ein brennendes Ziel (nicht
## der Boss), das verschwindet, mit dem ganzen Rest seines Brands auf einmal.

@export_group("Explosion")
## Schaden in Prozent des maximalen Lebens des Toten (Dungeon). Beispiel: 10.
@export var max_hp_percent: float = 10.0
## Umkreis der Explosion um den Toten in Einheiten (der Kreis des Getroffenen zählt mit). Beispiel:
## 110.
@export var radius_px: float = 110.0
## Wie stark die Explosion Lebensraub auslöst (1 = voll, 0 = gar nicht). Beispiel: 0,5.
@export var lifesteal_coefficient: float = 0.5


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("max_hp_percent", max_hp_percent))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("lifesteal_coefficient", lifesteal_coefficient)
	)
	return problems
