class_name EncounterScaling
extends RefCounted
## Skalierung eines Kampfes mit der Ausrüstung (PRD Seelenhirte, Abschnitte 4.1 und 4.2): Ziele
## bekommen mehr Leben, je mehr Schaden die Figur macht; Mechaniken machen mehr Schaden, je mehr
## Leben sie hat. Der Anteil (`share`, 0 bis 1) sagt, wie viel des Vorsprungs aufgehoben wird: 0 =
## keine Skalierung, 1 = Ausrüstung wird ganz aufgehoben.
##
## Wert = Grundwert × (1 + Anteil × (Verhältnis − 1)). Bewusst ohne Rundung (Daniel, 12.11.2026):
## Alle Zahlen bleiben genau.


## Das Leben eines Ziels: wächst mit dem Schaden pro Sekunde der Figur.
static func scale_target_hp(base_hp: float, profile: PlayerCombatProfile, share: float) -> float:
	return base_hp * _factor(profile.get_damage_ratio(), share)


## Der Schaden einer Mechanik: wächst mit dem maximalen Leben der Figur.
static func scale_damage(base_damage: float, profile: PlayerCombatProfile, share: float) -> float:
	return base_damage * _factor(profile.get_hp_ratio(), share)


static func _factor(ratio: float, share: float) -> float:
	return 1.0 + share * (ratio - 1.0)
