class_name GlassIceEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Glaseis" (Rang 2, PRD Talentbäume der Zauber 7.1): Gegner, die die Frostlanze
## eingefroren hat, zersplittern auch am nächsten vollen Treffer jeder anderen Quelle (Karte,
## Kunstwerk, Zweitzauber) mit einem Anteil dieses Treffers; Nebentakte und Brand-Takte nicht.

@export_group("Glaseis")
## Anteil des fremden Treffers, der als Scherben im Umkreis des Zersplitterns geht, in Prozent
## (größer als 0, höchstens 100). Beispiel: 60.
@export var damage_percent: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.glass_ice_percent = maxf(talents.glass_ice_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_glass_ice(damage_percent)


func validate() -> Array[String]:
	return _find_percent_problems(damage_percent)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
