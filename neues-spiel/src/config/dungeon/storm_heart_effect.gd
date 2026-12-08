class_name StormHeartEffect
extends AbilityUpgradeEffect
## Schlüsselstein Gewitterherz (PRD Karten, Builds und Entwicklungen 10.3): Ketten springen
## unbegrenzt (bis `max_jumps`, damit ein Wurf in einer großen Horde endet), verlieren aber je
## Sprung `loss_percent` statt des Anteils der Config. Ein Zuschlag je Sprung (Kettenmeister,
## Kettenwucht) multipliziert sich darauf (Daniel, 08.12.2026: ×1,08 × 0,85). Mehrere zählen nicht
## doppelt: Es gelten der größte Verlust und die größte Grenze.

@export_group("Kette")
## Verlust je Sprung in Prozent des vorigen Treffers (über 0, unter 100). Beispiel: 15.
@export var loss_percent: float = 15.0
## Höchstens so viele Sprünge je Wurf (ab 1); „unbegrenzt“ im Spiel. Beispiel: 40.
@export var max_jumps: int = 40


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_storm_heart(loss_percent, max_jumps)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, AbilityTag.Tag.CHAIN)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_storm_heart(loss_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(loss_percent) or loss_percent <= 0.0 or loss_percent >= 100.0:
		problems.append("loss_percent muss über 0 und unter 100 liegen (ist %s)." % loss_percent)
	if max_jumps < 1:
		problems.append("max_jumps muss mindestens 1 sein (ist %d)." % max_jumps)
	return problems


func stacks_with_copies() -> bool:
	return false
