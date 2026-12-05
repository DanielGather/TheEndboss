class_name FrostSeedEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Frostsaat" (Rang 6, PRD Talentbäume der Zauber 7.1): Jedes Zersplittern lässt
## einen Eiskristall am Ort liegen; der erste Gegner, der ihn berührt, friert sofort ein (wenn er
## nicht geschützt ist; Elite kürzer). Höchstens so viele Kristalle, der älteste vergeht.

@export_group("Frostsaat")
## So lange liegt ein Kristall in Millisekunden (größer als 0). Beispiel: 5000.
@export var duration_ms: float = 5000.0
## Umkreis des Kristalls in Einheiten (größer als 0); der Trefferkreis der Gegner zählt mit.
## Beispiel: 16.
@export var radius_px: float = 16.0
## Höchstens so viele Kristalle (mindestens 1). Beispiel: 3.
@export var max_crystals: int = 3


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.seed_duration_ms = maxf(talents.seed_duration_ms, duration_ms)
	talents.seed_radius_px = maxf(talents.seed_radius_px, radius_px)
	talents.seed_max_count = maxi(talents.seed_max_count, max_crystals)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_frost_seed(duration_ms, max_crystals)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("duration_ms", duration_ms)
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	if max_crystals < 1:
		problems.append("max_crystals muss mindestens 1 sein (ist %d)." % max_crystals)
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
