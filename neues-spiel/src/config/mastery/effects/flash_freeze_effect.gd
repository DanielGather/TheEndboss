class_name FlashFreezeEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Schockfrost" (Rang 3, PRD Talentbäume der Zauber 7.1): Friert ein Treffer der
## Lanze einen Gegner ein, frieren alle Gegner im Umkreis mit ein, die mindestens so viel Kälte
## tragen und nicht geschützt sind. Mitgefrorene lösen keinen weiteren Schockfrost aus.

@export_group("Schockfrost")
## Umkreis um den Eingefrorenen in Einheiten (größer als 0); der Trefferkreis zählt mit.
## Beispiel: 90.
@export var radius_px: float = 90.0
## So viel Kälte in Prozent der vollen braucht ein Nachbar (größer als 0, höchstens 100).
## Beispiel: 50.
@export var min_chill_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.flash_freeze_radius_px = maxf(talents.flash_freeze_radius_px, radius_px)
	talents.flash_freeze_min_chill_percent = maxf(
		talents.flash_freeze_min_chill_percent, min_chill_percent
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_flash_freeze(radius_px, min_chill_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(_find_percent_problems(min_chill_percent))
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
