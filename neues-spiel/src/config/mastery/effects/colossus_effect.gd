class_name ColossusEffect
extends AbilityUpgradeEffect
## Glutgeister-Form "Koloss" (Rang 4, PRD Talentbäume der Zauber 7.3): Ein einziger großer Geist mit
## dem Schaden aller (Zahl der Geister mal ein Stoß, mit den Preisen von Rudel); sein Stoß trifft
## alle Gegner im Umkreis um das Ziel. Mehr Geister machen ihn stärker statt zahlreicher.
## Lebensdauer und Neubildung wie ein Geist.

@export_group("Koloss")
## Umkreis seines Stoßes um das Ziel (größer als 0; der Flächen-Faktor gilt). Beispiel: 50.
@export var radius_px: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.form = EmberSpiritsTalents.Form.COLOSSUS
	talents.colossus_radius_px = maxf(talents.colossus_radius_px, radius_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_colossus(radius_px)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("radius_px", radius_px)
