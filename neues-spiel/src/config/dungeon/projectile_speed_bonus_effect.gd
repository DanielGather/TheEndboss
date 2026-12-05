class_name ProjectileSpeedBonusEffect
extends AbilityUpgradeEffect
## Mehr Geschosstempo in Prozent (neu, ohne Vorbild in TheIdle; Talent "Windfeuer" des
## Feuerball-Talentbaums, PRD Feuerball-Talentbaum 5). Stapel **addieren** sich wie beim Schaden:
## 2 mal 10 % = +20 %.

@export_group("Geschosstempo")
## Zuschlag auf die Fluggeschwindigkeit in Prozent (größer als 0, höchstens 100), additiv über alle
## Stapel. Beispiel: 15 = 15 % schneller.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_projectile_speed_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_projectile_speed_bonus(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE
