class_name EternalIceEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Ewiges Eis" (Rang 6, PRD Talentbäume der Zauber 7.1): Für Einfrierungen der
## Frostlanze endet der Schutz nach dem Auftauen früher.

@export_group("Ewiges Eis")
## Schutz nach dem Auftauen in Millisekunden (größer als 0; die Regeln der Zustände haben 4000).
## Beispiel: 2000.
@export var immunity_ms: float = 2000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	if talents.immunity_ms <= 0.0 or immunity_ms < talents.immunity_ms:
		talents.immunity_ms = immunity_ms


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_eternal_ice(immunity_ms)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("immunity_ms", immunity_ms)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
