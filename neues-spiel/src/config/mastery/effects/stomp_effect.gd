class_name StompEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Stampfen" (Rang 5, Vertiefung des Koloss, PRD Talentbäume der Zauber 7.3):
## Der Stoß des Koloss trifft in einem größeren Umkreis und stößt Getroffene von der Mitte weg.

@export_group("Stampfen")
## Umkreis des Stoßes statt dem des Koloss (größer als 0; es gilt der größere). Beispiel: 80.
@export var radius_px: float = 80.0
## So weit werden Getroffene von der Mitte weggestoßen (größer als 0). Beispiel: 40.
@export var push_px: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.colossus_radius_px = maxf(talents.colossus_radius_px, radius_px)
	talents.colossus_push_px = maxf(talents.colossus_push_px, push_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_stomp(radius_px, push_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_positive_problems("push_px", push_px))
	return problems
