class_name SoulShepherdScalingConfig
extends Resource
## Wie der Kampf gegen den Seelenhirten mit der Ausrüstung wächst (PRD Boss3_Seelenhirte, Abschnitt
## 4): Ziele bekommen mehr Leben, Mechaniken machen mehr Schaden, die Heilung der Figur ist
## gebremst. Gerechnet wird mit dem Profil der Figur beim Kampfstart (`PlayerCombatProfile`).

@export_group("Skalierung")
## Ist die Skalierung eingeschaltet? Aus: alle Werte sind die Grundwerte, die Heilung wirkt voll.
@export var enabled: bool = true
## Anteil, mit dem das Leben der Ziele dem Schaden der Figur folgt (0 = gar nicht, 1 = Ausrüstung
## wird ganz aufgehoben).
@export var target_hp_scaling_share: float = 0.7
## Anteil, mit dem der Schaden der Mechaniken dem Leben der Figur folgt (0 bis 1).
@export var damage_scaling_share: float = 0.7

@export_group("Heilung")
## Seelenkälte: Faktor auf Regeneration und Lebensraub der Figur, den ganzen Kampf (0 bis 1).
@export var healing_multiplier: float = 0.5
## Seelenbrand: zusätzlicher Faktor nach einem Treffer einer Mechanik (0 bis 1).
@export var soulburn_healing_multiplier: float = 0.5
## Wie lange Seelenbrand nach einem Treffer anhält, in Sekunden. Ein neuer Treffer setzt neu.
@export var soulburn_s: float = 8.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var shares: Dictionary[String, float] = {
		"target_hp_scaling_share": target_hp_scaling_share,
		"damage_scaling_share": damage_scaling_share,
		"healing_multiplier": healing_multiplier,
		"soulburn_healing_multiplier": soulburn_healing_multiplier,
	}
	for value_name in shares:
		var value := shares[value_name]
		if not is_finite(value) or value < 0.0 or value > 1.0:
			problems.append("%s muss zwischen 0 und 1 liegen (ist %s)." % [value_name, value])
	if not is_finite(soulburn_s) or soulburn_s < 0.0:
		problems.append("soulburn_s muss endlich und mindestens 0 sein (ist %s)." % soulburn_s)
	return problems
