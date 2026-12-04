class_name AuraTickSpeedEffect
extends AbilityUpgradeEffect
## Auren ticken schneller (Meisterschaft „Flächen“, PRD Berufungen und Passivbaum 5.4): Fähigkeiten
## mit dem Tag Aura (Flammenmantel, Feuersturm, Weltenbrand; alle nur im Dungeon) bekommen kürzere
## Abstände ihrer Takte. Wirkt wie eine Verkürzung der Abklingzeit, die nur Auren trifft: `percent`
## schneller heißt Abstand durch (1 + `percent` / 100).

@export_group("Takt")
## So viel Prozent schneller ticken Auren (größer als 0, höchstens 100). Beispiel: 10.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_cooldown_reduction(
		get_cooldown_reduction_percent(), CooldownReductionEffect.Stacking.MULTIPLICATIVE
	)


## Dieselbe Wirkung als Verkürzung der Abklingzeit in Prozent (10 % schneller = rund 9,1 % kürzer).
func get_cooldown_reduction_percent() -> float:
	return 100.0 * (1.0 - 1.0 / (1.0 + percent / 100.0))


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_cooldown_reduction(get_cooldown_reduction_percent())


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, AbilityTag.Tag.AURA)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
