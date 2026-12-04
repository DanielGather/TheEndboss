class_name SpecializationRules
extends RefCounted
## Die Meisterschaften der Figur (PRD Berufungen und Passivbaum 5.4), aus den Regeln der gewählten
## Meisterschaften zusammengezählt: je Art eine Summe (eine neue Instanz der Regel, nie die aus der
## Config). `CharacterRules` legt das Objekt an und gibt es über `get_specialization` heraus; Leben
## (`PlayerVitals`), Treffer, Zustände, Zaubernde, Blink, Geschosse und Flächen lesen ihre Summe.
## Ohne Meisterschaft stehen alle Zahlen auf „nichts“. Nach dem Anlegen nicht mehr verändert.

## Mehr Schaden je Treffer unter Bedingungen (Angriff B/C, Krit C, Elemente B).
var hit: HitConditionDamageRule = HitConditionDamageRule.new()
## Zustände: Dauer, Zustandsstärke, Lebensraub des Brands (Krit A, Elemente A/C, Erneuerung B).
var conditions: ConditionSpecializationRule = ConditionSpecializationRule.new()
## Leben, Barriere, Regeneration und Heilung (Leben A/B/C, Erneuerung A/C).
var life: LifeSpecializationRule = LifeSpecializationRule.new()
## Würfe des Start-Zaubers (Angriff A, Krit B, Tempo B, Geschosse C).
var casting: CastSpecializationRule = CastSpecializationRule.new()
## Blink (Tempo A/C).
var blink: BlinkSpecializationRule = BlinkSpecializationRule.new()
## Geschosse (Geschosse A/B).
var projectile: ProjectileSpecializationRule = ProjectileSpecializationRule.new()
## Flächen (Flächen A/B).
var area: AreaSpecializationRule = AreaSpecializationRule.new()


## Zählt `rule` in seine Summe, wenn es eine Regel der Meisterschaften ist. Gibt zurück, ob es eine
## war.
func take(rule: PassiveRuleDef) -> bool:
	if rule is HitConditionDamageRule:
		hit.add_from(rule as HitConditionDamageRule)
	elif rule is ConditionSpecializationRule:
		conditions.add_from(rule as ConditionSpecializationRule)
	elif rule is LifeSpecializationRule:
		life.add_from(rule as LifeSpecializationRule)
	elif rule is CastSpecializationRule:
		casting.add_from(rule as CastSpecializationRule)
	elif rule is BlinkSpecializationRule:
		blink.add_from(rule as BlinkSpecializationRule)
	elif rule is ProjectileSpecializationRule:
		projectile.add_from(rule as ProjectileSpecializationRule)
	elif rule is AreaSpecializationRule:
		area.add_from(rule as AreaSpecializationRule)
	else:
		return false
	return true
