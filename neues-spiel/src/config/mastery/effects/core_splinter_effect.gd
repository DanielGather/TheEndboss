class_name CoreSplinterEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Kernsplitter" (Rang 5, nach Frostkern, PRD Talentbäume der Zauber 7.1): Jeder
## eingefrorene Gegner im Umkreis des Frostkerns zersplittert wie bei einem direkten Treffer
## (Schaden vom Treffer am Ziel), höchstens so viele je Wurf.

@export_group("Kernsplitter")
## Höchstens so viele Zersplitterte je Wurf (mindestens 1). Beispiel: 6.
@export var max_shatters: int = 6


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.core_shatter_max = maxi(talents.core_shatter_max, max_shatters)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_core_splinter(max_shatters)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_shatters < 1:
		problems.append("max_shatters muss mindestens 1 sein (ist %d)." % max_shatters)
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
