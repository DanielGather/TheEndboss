class_name FrostPathEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Reifbahn" (Rang 2, PRD Talentbäume der Zauber 7.1): Gegner, deren Kreis knapp
## neben der Bahn der Lanze liegt und die sie nicht trifft, bekommen einen Teil der Kälte eines
## Lanzentreffers, ohne Schaden; einmal je Lanze und Gegner.

@export_group("Reifbahn")
## So weit neben der Bahn (Rand des Gegners zum Rand der Lanze) wirkt die Kälte, in Einheiten
## (größer als 0). Beispiel: 40.
@export var distance_px: float = 40.0
## Anteil der Kälte eines Lanzentreffers in Prozent (größer als 0, höchstens 100). Beispiel: 25.
@export var chill_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.frost_path_px = maxf(talents.frost_path_px, distance_px)
	talents.frost_path_percent = maxf(talents.frost_path_percent, chill_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_frost_path(distance_px, chill_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("distance_px", distance_px)
	problems.append_array(_find_percent_problems(chill_percent))
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
