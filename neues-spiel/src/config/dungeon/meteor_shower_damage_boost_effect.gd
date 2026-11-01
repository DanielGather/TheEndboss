class_name MeteorShowerDamageBoostEffect
extends AbilityUpgradeEffect
## Mehr Schaden der Meteore (`meteorShowerDamageBoost`): Stapel addieren sich und wirken einmal auf
## den Basisschaden (wie `DamageBonusEffect`).

@export_group("Schaden")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Referenzwert
## (percent): 20.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_meteor_shower_damage_boost(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_meteor_damage_boost(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
