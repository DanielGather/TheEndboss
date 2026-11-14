class_name SunfireEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Sonnenfeuer" (Rang 4, PRD Feuerball-Talentbaum 5, neu): Der Feuerball ist viel
## größer (Trefferkreis und Bild) und durchschlägt jeden Gegner, fliegt dafür langsamer und kommt
## seltener.

@export_group("Sonnenfeuer")
## Faktor auf Trefferkreis und Bild (größer als 0). Beispiel: 2,5 = zweieinhalbmal so groß.
@export var size_multiplier: float = 2.5
## Faktor auf die Fluggeschwindigkeit (größer als 0). Beispiel: 0,6 = 40 % langsamer.
@export var speed_multiplier: float = 0.6
## Faktor auf die Abklingzeit (größer als 0). Beispiel: 1,5 = 50 % länger.
@export var cooldown_multiplier: float = 1.5


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_sunfire(size_multiplier)
	tally.add_projectile_speed_factor(speed_multiplier)
	tally.add_cooldown_factor(cooldown_multiplier)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_sunfire(size_multiplier, speed_multiplier, cooldown_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("size_multiplier", size_multiplier))
	problems.append_array(ConfigChecks.find_positive_problems("speed_multiplier", speed_multiplier))
	problems.append_array(
		ConfigChecks.find_positive_problems("cooldown_multiplier", cooldown_multiplier)
	)
	return problems
