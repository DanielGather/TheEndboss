class_name ChainReactionEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Kettenreaktion" (Rang 6, PRD Talentbäume der Zauber 5): Stirbt ein Gegner,
## den die Kette eines Wurfs getroffen hat, springt sie danach noch einmal weiter, vom Ende der
## Hauptkette zum nächsten noch nicht getroffenen Gegner, höchstens so oft je Wurf
## (`ChainReaction`).

@export_group("Kettenreaktion")
## Höchstens so viele Sprünge mehr je Wurf (mindestens 1). Beispiel: 3.
@export var max_extra_jumps: int = 3


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.reaction_max_jumps = maxi(talents.reaction_max_jumps, max_extra_jumps)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_chain_reaction(max_extra_jumps)


func validate() -> Array[String]:
	if max_extra_jumps < 1:
		return ["max_extra_jumps muss mindestens 1 sein."] as Array[String]
	return [] as Array[String]
