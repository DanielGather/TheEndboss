class_name LastFrostEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Notfrost" (Rang 8, PRD Talentbäume der Zauber 7.1): Unter einem Anteil am
## Leben friert jede Lanze ihr erstes Ziel sofort ein, wenn es nicht geschützt ist (Elite kürzer).
## Nur am Hauptzauber (der gebundene kennt das Leben der Figur nicht).

@export_group("Notfrost")
## Unter diesem Anteil am Leben in Prozent (größer als 0, höchstens 100). Beispiel: 35.
@export var hp_percent: float = 35.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.last_frost_hp_percent = maxf(talents.last_frost_hp_percent, hp_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_last_frost(hp_percent)


func validate() -> Array[String]:
	return _find_percent_problems(hp_percent)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
