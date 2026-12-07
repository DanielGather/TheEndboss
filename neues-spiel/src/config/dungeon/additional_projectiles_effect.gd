class_name AdditionalProjectilesEffect
extends AbilityUpgradeEffect
## Zusätzliche Projektile (`additionalProjectiles`, Upgrade "Doppelschuss"): `count` weitere
## Schüsse, gleichmäßig über [-angle, +angle] verteilt. Bei einem Stapel mit `count` 2 sind es
## genau -angle und +angle. Mehrere Stapel addieren die Anzahl; Winkel und Faktor gibt der erste
## Stapel vor (alle Stapel einer Option tragen dieselben Werte).

@export_group("Projektile")
## Anzahl zusätzlicher Projektile, die dieser Stapel beiträgt. Referenzwert (count): 2.
@export var count: int = 0
## Winkel-Versatz in Grad, symmetrisch als -angle/+angle angewendet. Referenzwert
## (angleOffsetDeg): 30.
@export var angle_offset_deg: float = 0.0
## Schaden eines zusätzlichen Projektils relativ zum Standard-Schuss; 1 = gleicher Schaden.
## Referenzwert (damageMultiplier): 1.
@export var damage_multiplier: float = 1.0
## Behalten die Projektile dieses Stapels ihren eigenen `damage_multiplier`, auch wenn ein anderer
## Stapel den gemeinsamen Faktor vorgibt? Sie geben ihn dann auch nicht vor (Splitterhandschuhe:
## volle Geschosse neben Runen mit halben, PRD Boss-Ressourcen und Unikate 5.2). Aus = wie bisher.
@export var keeps_own_damage: bool = false


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_additional_projectiles(count, angle_offset_deg, damage_multiplier, keeps_own_damage)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_additional_projectiles(count, angle_offset_deg)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if count < 1:
		problems.append("count muss mindestens 1 sein (ist %d)." % count)
	problems.append_array(ConfigChecks.find_positive_problems("angle_offset_deg", angle_offset_deg))
	problems.append_array(
		ConfigChecks.find_positive_problems("damage_multiplier", damage_multiplier)
	)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE
