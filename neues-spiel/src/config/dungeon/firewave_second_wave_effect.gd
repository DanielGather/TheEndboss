class_name FirewaveSecondWaveEffect
extends AbilityUpgradeEffect
## Stufe 5 der Feuerwelle (PRD Fähigkeiten-Upgrades 6): Nach jedem Puls folgt kurz danach ein
## zweiter, gleich starker.

@export_group("Zweite Welle")
## Zeit zwischen erstem und zweitem Puls in Millisekunden (größer als 0). Beispiel: 400.
@export var delay_ms: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_second_wave(delay_ms)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_second_wave(delay_ms)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("delay_ms", delay_ms)
