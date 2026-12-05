class_name RemoteDetonatorEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Fernzünder" (Rang 6, PRD Talentbäume der Zauber 7.4): Liegt eine scharfe Mine
## eine Zeit lang unberührt, zündet sie, sobald ein Gegner im größeren Umkreis ist, und trifft dann
## so weit. Mit der Zeitbombe ohne Wirkung.

@export_group("Fernzünder")
## So lange muss die scharfe Mine unberührt liegen, in Millisekunden (größer als 0).
## Beispiel: 3000.
@export var idle_ms: float = 3000.0
## So viel Mal so groß wie der Umkreis der Explosion (größer als 0). Beispiel: 2.
@export var radius_factor: float = 2.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.remote_idle_ms = idle_ms
	talents.remote_radius_factor = maxf(talents.remote_radius_factor, radius_factor)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_remote(idle_ms, radius_factor)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("idle_ms", idle_ms)
	problems.append_array(ConfigChecks.find_positive_problems("radius_factor", radius_factor))
	return problems
