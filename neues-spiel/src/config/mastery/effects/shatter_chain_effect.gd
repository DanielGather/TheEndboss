class_name ShatterChainEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Splitterkette" (Rang 3, PRD Talentbäume der Zauber 7.1): Treffen Scherben
## einen anderen eingefrorenen Gegner, zersplittert auch er (seine Scherben rechnen vom selben
## Treffer), höchstens so viele je Lanze.

@export_group("Splitterkette")
## So viele weitere Eingefrorene zersplittern höchstens je Lanze (mindestens 1). Beispiel: 4.
@export var max_extra_shatters: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.shatter_chain_max = maxi(talents.shatter_chain_max, max_extra_shatters)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_shatter_chain(max_extra_shatters)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_extra_shatters < 1:
		problems.append("max_extra_shatters muss mindestens 1 sein (ist %d)." % max_extra_shatters)
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
