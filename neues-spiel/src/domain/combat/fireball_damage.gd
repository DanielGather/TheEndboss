class_name FireballDamage
extends RefCounted
## Der Schaden eines Feuerball-Treffers (`rollFireballDamage` in fireball.behavior.ts in TheIdle):
## ein reiner Wurf aus den Charakterwerten, ohne Szene und Zeit (Regel 5). Schaden, Krit-Chance und
## Krit-Faktor kommen aus `FireballCombatStats` (Regel 9), der Zufall als `RandomNumberGenerator`.
## Pro Treffer wird gewürfelt (PRD: "Pro Treffer würfeln; bei Krit Schaden mal critDamage").


## Würfelt einen Treffer: genau eine Zufallszahl, danach entscheidet `resolve_damage`.
static func roll_fireball_damage(
	stats: FireballCombatStats, rng: RandomNumberGenerator
) -> DamageRoll:
	return resolve_damage(stats, rng.randf())


## Der reine Kern: Ein Wurf unter der Krit-Chance ist ein Krit (wie `random() < critChance` der
## Referenz). `randf()` liefert Werte in [0, 1] und damit auch genau 1,0; bei 100 % Chance zählt
## deshalb jeder Wurf, sonst wäre ein Wurf von 1,0 ein Fehlschlag und "100 % Krit" nicht jeder
## Treffer. Bei 0 % trifft kein Wurf (er müsste unter 0 liegen).
static func resolve_damage(stats: FireballCombatStats, crit_roll: float) -> DamageRoll:
	var is_crit := stats.crit_chance >= 1.0 or crit_roll < stats.crit_chance
	var hit_damage := stats.damage * stats.crit_damage if is_crit else stats.damage
	return DamageRoll.create(hit_damage, is_crit)
