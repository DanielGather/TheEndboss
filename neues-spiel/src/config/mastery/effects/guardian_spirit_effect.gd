class_name GuardianSpiritEffect
extends AbilityUpgradeEffect
## Glutgeister-Talent "Schutzgeist" (Rang 2, PRD Talentbäume der Zauber 7.3): Stöße an Gegnern nahe
## der Figur stoßen sie von ihr weg (die stärkere Verschiebung am Treffer gilt).

@export_group("Schutzgeist")
## Höchstens so weit von der Figur steht ein Gegner, den der Stoß wegstößt (größer als 0). Beispiel:
## 100.
@export var radius_px: float = 100.0
## So weit wird er von der Figur weggestoßen, in Einheiten (größer als 0). Beispiel: 50.
@export var push_px: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.guard_radius_px = maxf(talents.guard_radius_px, radius_px)
	talents.guard_push_px = maxf(talents.guard_push_px, push_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.describe_guard(radius_px, push_px)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	problems.append_array(ConfigChecks.find_positive_problems("push_px", push_px))
	return problems
