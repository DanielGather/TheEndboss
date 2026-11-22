class_name EternalEmberEffect
extends AbilityUpgradeEffect
## Die Verschmelzung „Ewige Glut“ aus Phönixasche und Glutherz (PRD Fähigkeiten-Wandlung 5.3): Die
## Phönixasche lädt sich nach dem Auslösen wieder auf (`PhoenixRevive.advance_recharge`); war sie
## bei der Wahl schon verbraucht, beginnt das Aufladen sofort. Die Wirkung von Glutherz bleibt
## (`AbilityUpgradeOption.keeps_required_effects`).

@export_group("Aufladen")
## So lange braucht die Phönixasche nach dem Auslösen, bis sie wieder bereit ist, in Sekunden
## (größer als 0). Beispiel: 120.
@export var recharge_sec: float = 120.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.eternal_ember = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_eternal_ember(recharge_sec)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("recharge_sec", recharge_sec)
