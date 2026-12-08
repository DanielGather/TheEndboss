class_name CardHitStats
extends RefCounted
## Die Werte eines Zaubers, die die Bedingungs-Karten am Treffer brauchen (`CardHitEffects`): die
## Summe im Topf „erhöht“, Krit-Chance und Krit-Schaden und ob er überhaupt kritisch treffen kann.

## Erhöhter Schaden des Zaubers in Prozent (Karten, Ausrüstung, Passivbaum zusammen).
var increased_percent: float = 0.0
## Krit-Chance (Anteil 0 bis 1).
var crit_chance: float = 0.0
## Krit-Schaden als Faktor (1,5 = ein Krit macht 150 %).
var crit_damage: float = 1.5
## Kann der Zauber kritisch treffen (nicht mit „Trifft nie kritisch“)?
var allows_crit: bool = true


## Die Werte aus den Endwerten der Figur und den Effekten, die für den Zauber gelten.
static func from_tally(tally: AbilityEffectTally, character: AbilityCharacterStats) -> CardHitStats:
	var stats := CardHitStats.new()
	stats.increased_percent = tally.damage_bonus_percent + character.attack_increased_percent
	stats.allows_crit = tally.trade_shape.allows_crit()
	stats.crit_chance = minf(1.0, tally.get_crit_chance(character.crit_chance))
	stats.crit_damage = tally.trade_shape.get_crit_damage(character.crit_damage)
	return stats
