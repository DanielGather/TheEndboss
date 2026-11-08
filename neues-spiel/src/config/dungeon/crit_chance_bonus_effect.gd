class_name CritChanceBonusEffect
extends AbilityUpgradeEffect
## Mehr Krit-Chance der Fähigkeiten im Lauf (Karte "Scharfes Auge" in mehreren Seltenheiten). Stapel
## **addieren** sich in Prozentpunkten auf die Krit-Chance aus den Endwerten (5 % + 3 % = 8 %), bei
## höchstens 100 %. Gilt für alle Fähigkeiten (Regel 9).

@export_group("Krit-Chance")
## Zuschlag in Prozentpunkten (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 3.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_crit_chance_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_chance(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
