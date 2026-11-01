class_name DamageBonusEffect
extends AbilityUpgradeEffect
## Mehr Schaden in Prozent (`damageBonus`, Upgrade "Verstärkter Feuerball"). Stapel **addieren**
## sich und wirken einmal als Gesamtprozentsatz (2 mal 5 % = +10 %, nicht 1,05 mal 1,05): Beim
## Schaden gibt es keine Grenze wie bei der Abklingzeit, und "+5 % je Stapel" ist leichter zu
## verstehen.

@export_group("Schaden")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Referenzwert
## (percent): 5.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_damage_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_bonus(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
