class_name FrostCoreEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Frostkern" (Rang 4, Form, PRD Talentbäume der Zauber 7.1): Kein Durchschlag.
## Beim ersten Treffer platzt die Lanze in Kälte: Alle anderen Gegner im Umkreis bekommen die volle
## Kälte eines Lanzentreffers, aber keinen Schaden. Das Ziel nimmt den Treffer wie gewohnt.

@export_group("Frostkern")
## Umkreis der Kälte um die Lanze in Einheiten (größer als 0); der Trefferkreis zählt mit.
## Beispiel: 110.
@export var radius_px: float = 110.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.form = FrostLanceTalents.Form.FROST_CORE
	talents.core_radius_px = maxf(talents.core_radius_px, radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_frost_core(radius_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("radius_px", radius_px)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
