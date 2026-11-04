class_name MoveSpeedBonusEffect
extends AbilityUpgradeEffect
## Mehr Bewegungsgeschwindigkeit der Figur im Lauf (Karte "Schnelle Füße" in mehreren Seltenheiten).
## Stapel **addieren** sich und wirken einmal auf den Endwert `move_speed` im Dungeon. Gilt für den
## ganzen Lauf, nicht für eine Fähigkeit.

@export_group("Tempo")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 5.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_move_speed_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_move_speed(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
