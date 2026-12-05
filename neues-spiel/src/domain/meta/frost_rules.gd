class_name FrostRules
extends RefCounted
## Die Regeln des Frostwebers (PRD Zauber, Auslöser, Runenwörter 4.8), aus `CharacterRules`
## herausgelöst und dort einmal zusammengezählt (`CharacterRules.get_frost`): mehr Schaden gegen
## eingefrorene Gegner (`CharacterRules.get_hit_damage_factor`), weniger Schaden von unterkühlten
## und die beiden Kernregeln Scherbenregen und Eispanzer (je die erste ihrer Art). Kälte, die
## langsamer verfällt, und längeres Einfrieren stehen in `ConditionBoostRule`. Ohne Regel ändert
## es nichts.

## Prozent mehr Schaden gegen eingefrorene (im Boss-Kampf spröde) Gegner, additiv.
var frozen_damage_percent: float = 0.0
## Faktor auf den Schaden unterkühlter Gegner an der Figur (1 = unverändert), multiplikativ.
var chilled_enemy_damage_factor: float = 1.0
## Scherbenregen, oder `null`.
var shatter_rain: ShatterRainRule = null
## Eispanzer, oder `null`.
var freeze_barrier: FreezeBarrierRule = null


## Nimmt `rule` auf, wenn sie eine Regel des Frostwebers ist; gibt zurück, ob sie eine war.
func take(rule: PassiveRuleDef) -> bool:
	if rule is FrozenTargetDamageRule:
		frozen_damage_percent += (rule as FrozenTargetDamageRule).damage_percent
	elif rule is ChilledEnemyWeaknessRule:
		chilled_enemy_damage_factor *= (
			1.0 - (rule as ChilledEnemyWeaknessRule).damage_reduction_percent / 100.0
		)
	elif rule is ShatterRainRule:
		shatter_rain = shatter_rain if shatter_rain != null else rule as ShatterRainRule
	elif rule is FreezeBarrierRule:
		freeze_barrier = freeze_barrier if freeze_barrier != null else rule as FreezeBarrierRule
	else:
		return false
	return true
