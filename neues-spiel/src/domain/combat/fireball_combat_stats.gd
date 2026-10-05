class_name FireballCombatStats
extends RefCounted
## Die Charakterwerte, die der Feuerball braucht (`FireballCombatStats` in fireball.behavior.ts in
## TheIdle): Grundschaden, Krit-Chance, Krit-Schaden und Abklingzeit-Verringerung (Regel 9). Die
## Zahlen kommen aus den Endwerten (`from_final_stats`, `readPlayerCombatSnapshot` in BossGame.ts),
## nie aus der `FireballConfig`. Nach `create` wird das Objekt nie verändert; ändern sich die
## Endwerte (`GameState.stats_changed`), entsteht ein neues.

## Grundschaden pro Treffer (`attack_damage`).
var damage: float
## Chance auf einen kritischen Treffer, 0 bis 1 (`crit_chance`).
var crit_chance: float
## Faktor, mit dem ein kritischer Treffer den Schaden vervielfacht, 2 = 200 % (`crit_damage`).
var crit_damage: float
## Abklingzeit-Verringerung, 0 bis 1 (`cooldown_reduction`).
var cooldown_reduction: float


static func create(
	attack_damage: float, crit_chance_value: float, crit_damage_factor: float, reduction: float
) -> FireballCombatStats:
	var stats := FireballCombatStats.new()
	stats.damage = attack_damage
	stats.crit_chance = crit_chance_value
	stats.crit_damage = crit_damage_factor
	stats.cooldown_reduction = reduction
	return stats


## Die Werte des Feuerballs aus den Endwerten des Charakters (jeweils der begrenzte `total`).
static func from_final_stats(final_stats: FinalStats) -> FireballCombatStats:
	return create(
		final_stats.attack_damage.total,
		final_stats.crit_chance.total,
		final_stats.crit_damage.total,
		final_stats.cooldown_reduction.total
	)
