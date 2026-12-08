class_name SpellFusionEffect
extends AbilityUpgradeEffect
## Eine Verschmelzung des Start-Zaubers mit einer Zusatz-Fähigkeit (PRD Karten, Builds und
## Entwicklungen 9.5), angeboten ab Zauberrang 10. Die Zusatz-Fähigkeit wirkt weiter wie auf
## Stufe 5 (Daniel, 08.12.2026) und löst bei jedem Takt Würfe des Start-Zaubers mit voller Gestalt
## der Talente aus; sie belegt danach keinen Platz mehr.
## - Glutring (Welle): Jede Welle wirft rundum `count` Feuerbälle mit `damage_percent`.
## - Gewitterkrone (Mantel): Jeder Takt des Mantels, der jemanden trifft, löst `count` Kettenblitze
##   mit `damage_percent` aus, von dir aus auf einen Getroffenen.

enum Trigger {
	## Jede Welle der Welle (Glutring).
	WAVE_PULSE,
	## Jeder Takt des Mantels (Gewitterkrone).
	CLOAK_TICK,
}

## Wann die Verschmelzung wirft.
@export var trigger: Trigger = Trigger.WAVE_PULSE
## So viele Würfe je Auslösung, mindestens 1. Beispiel: 8 (Glutring), 1 (Gewitterkrone).
@export var count: int = 1
## Schaden eines Wurfs in Prozent des eigenen Wurfs, größer als 0. Beispiel: 60.
@export var damage_percent: float = 100.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.spell_fusion = self


## Der Anteil eines Wurfs als Faktor (0,6 = 60 %).
func get_damage_factor() -> float:
	return damage_percent / 100.0


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_spell_fusion(self)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	if not is_finite(damage_percent) or damage_percent <= 0.0:
		problems.append("damage_percent muss größer als 0 sein (ist %s)." % damage_percent)
	return problems
