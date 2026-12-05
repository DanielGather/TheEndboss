class_name BreakingEdgeEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Bruchkante" (Rang 5, nach Gletscher, PRD Talentbäume der Zauber 7.1):
## Schmilzt die Eiswand, zerspringt sie: Jeder Gegner, den sie gerade festhält, zersplittert, als
## wäre er eingefroren (Anteil des Zersplitterns aus der Config der Frostlanze, mit allen Talenten
## des Zersplitterns).

@export_group("Bruchkante")
## Zersplittern die Festgehaltenen, wenn die Wand schmilzt? Ohne Haken tut das Talent nichts.
@export var breaks_on_melt: bool = true


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.breaks_on_melt = talents.breaks_on_melt or breaks_on_melt


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_breaking_edge()


func validate() -> Array[String]:
	if not breaks_on_melt:
		return ["breaks_on_melt muss an sein (sonst tut das Talent nichts)."] as Array[String]
	return [] as Array[String]


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
