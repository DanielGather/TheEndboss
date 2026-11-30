class_name PassiveZone
extends RefCounted
## Die Sektoren des Passivbaums (PRD Stäbe/Runen/Passivbaum 7.3): drei Hauptsektoren und die drei
## Mischzonen dazwischen. Namen, Farben, Winkel und Leitwerte stehen je Sektor in einem
## `PassiveZoneDef`.

enum Zone {
	## Angriff, Krit, Geschosse, Flächen.
	DESTRUCTION,
	## Mischzone Zerstörung/Gewandtheit.
	DESTRUCTION_AGILITY,
	## Tempo, Abklingzeit, Geschosstempo, Aufsammelradius.
	AGILITY,
	## Mischzone Gewandtheit/Beständigkeit.
	AGILITY_RESILIENCE,
	## Leben, Regeneration, Lebensraub.
	RESILIENCE,
	## Mischzone Beständigkeit/Zerstörung.
	RESILIENCE_DESTRUCTION,
}


## Der Abstand zweier Winkel in Grad (0 bis 180).
static func angle_gap_deg(first_deg: float, second_deg: float) -> float:
	return absf(rad_to_deg(angle_difference(deg_to_rad(first_deg), deg_to_rad(second_deg))))
