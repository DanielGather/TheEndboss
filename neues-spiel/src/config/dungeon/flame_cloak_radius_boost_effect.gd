class_name FlameCloakRadiusBoostEffect
extends AbilityUpgradeEffect
## Größerer Radius des Flammenmantels (`flameCloakRadiusBoost`): Stapel **addieren** sich und wirken
## einmal auf den Basisradius (2 mal 15 % = +30 %, nicht 1,15 mal 1,15), wie `DamageBonusEffect`.

@export_group("Radius")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Referenzwert
## (percent): 15.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_flame_cloak_radius_boost(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_radius_boost(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
