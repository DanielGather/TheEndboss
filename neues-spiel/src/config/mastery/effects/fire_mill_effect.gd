class_name FireMillEffect
extends AbilityUpgradeEffect
## Meisterkarte "Feuermühle" des Leuchtfeuers (PRD Talentbäume der Zauber 7.2): Überstrichene
## Gegner werden in Drehrichtung gestoßen (kein Aufprall). Stufe 2: Eine Runde ist kürzer.

@export_group("Feuermühle")
## So weit wird ein Überstrichener gestoßen, in Einheiten (größer als 0). Beispiel: 40.
@export var push_px: float = 40.0
## Eine Runde in Millisekunden statt der des Leuchtfeuers (0 = unverändert; es gilt die kürzere).
## Beispiel: 1500 auf Stufe 2.
@export var round_ms: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.mill_push_px = maxf(talents.mill_push_px, push_px)
	if round_ms > 0.0:
		var current := talents.mill_round_ms
		talents.mill_round_ms = round_ms if current <= 0.0 else minf(current, round_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.forms.describe_mill(push_px, round_ms)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("push_px", push_px)
	if round_ms < 0.0:
		problems.append("round_ms darf nicht negativ sein (ist %s)." % round_ms)
	return problems
