class_name CritDamageBonusEffect
extends AbilityUpgradeEffect
## Mehr Krit-Schaden der Fähigkeiten im Lauf (Karte "Tödliche Wucht" in mehreren Seltenheiten).
## Stapel **addieren** sich in Prozentpunkten auf den Krit-Schaden aus den Endwerten (200 % + 15 %
## = 215 %, also Faktor 2,15). Gilt für alle Fähigkeiten (Regel 9).

@export_group("Krit-Schaden")
## Zuschlag in Prozentpunkten (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 15.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_crit_damage_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_damage(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
