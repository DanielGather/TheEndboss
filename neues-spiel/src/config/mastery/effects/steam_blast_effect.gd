class_name SteamBlastEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Dampfstoß" (Rang 6, PRD Talentbäume der Zauber 7.1): Trifft die Lanze als
## Frost einen brennenden Gegner, löscht sie den Brand; er nimmt sofort den ganzen restlichen
## Brandschaden mit Zuschlag (wie ein Brand-Takt ohne Elementfaktor; Kill für die Frostlanze).

@export_group("Dampfstoß")
## Zuschlag auf den restlichen Brandschaden in Prozent (größer als 0). Beispiel: 50.
@export var bonus_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.steam_bonus_percent = maxf(talents.steam_bonus_percent, bonus_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_steam_blast(bonus_percent)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("bonus_percent", bonus_percent)


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
