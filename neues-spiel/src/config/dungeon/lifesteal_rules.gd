class_name LifestealRules
extends Resource
## Die Regeln für Lebensraub im Dungeon (`LifestealRules` in PRD Fähigkeiten-Upgrades 10.2): ob er
## wirkt und wie viel er höchstens heilt. Die Heilung eines Treffers ist `Schaden mal Lebensraub
## (nach Gewichtung) mal Koeffizient der Fähigkeit`; sie zieht von einem Heilbudget ab, das jede
## Sekunde um diesen Anteil des maximalen Lebens wächst (höchstens eine Sekunde im Vorrat). Nur
## Lebensraub nutzt das Budget: Regeneration, Glutherz und Phönixasche sind davon unabhängig.

@export_group("Lebensraub")
## Wirkt Lebensraub im Dungeon? Ein späterer Modifikator kann ihn abschalten.
@export var enabled: bool = true
## Höchste Heilung durch Lebensraub pro Sekunde als Anteil des maximalen Lebens, von 0 bis 1.
## Beispiel: 0,02 = 2 % pro Sekunde.
@export_range(0.0, 1.0, 0.005) var max_heal_per_sec_ratio: float = 0.02


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	return ConfigChecks.find_range_problems(
		"max_heal_per_sec_ratio", max_heal_per_sec_ratio, 0.0, 1.0
	)
