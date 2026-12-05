class_name LanceChillEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Klirrkälte" (Rang 1, PRD Talentbäume der Zauber 7.1): Die Lanze füllt mehr
## Kälte (Faktor der Config mal diesen Zuschlag).

@export_group("Klirrkälte")
## Zuschlag auf die Kälte der Lanze in Prozent (größer als 0). Beispiel: 25 (Faktor 2,0 → 2,5).
@export var chill_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.lance_talents.chill_bonus_percent += chill_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_chill(chill_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("chill_percent", chill_percent)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
