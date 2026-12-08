class_name ChainStartTargetsEffect
extends AbilityUpgradeEffect
## Weitere Startziele des Kettenblitzes (Zauberkarte Zweig, PRD Karten, Builds und Entwicklungen
## 9.2): Jeder Wurf beginnt zusätzlich an so vielen weiteren Gegnern, je ein ganzer Kettenblitz
## mit vollem Schaden, auf die nächsten Gegner nach dem ersten Ziel. Stapel addieren sich.

@export_group("Startziele")
## Weitere Startziele je Wurf, mindestens 1.
@export var count: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.chain_shape.extra_start_targets += count


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_start_targets(count)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.IMPROVEMENT
