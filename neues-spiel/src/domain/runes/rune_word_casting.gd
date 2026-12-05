class_name RuneWordCasting
extends RefCounted
## Die Zusatzregeln der Runenwörter, die am Wurf hängen (PRD Zauber, Auslöser, Runenwörter 6.3,
## Etappe 13), im Dungeon (`DungeonTriggers`) und im Boss-Kampf (`ArenaTriggers`) gleich:
## Sperrfeuer (jeder n-te Wurf hat ein Vielfaches seiner Geschosse; der Zähler wie bei Überladung)
## und Herzfeuer (mehr Schaden bei fast vollem Leben; die Kosten je Wurf zahlt
## `CorruptionCast.pay_cost`). Dazu die Obergrenze je Sekunde der Gewitterzelle. Reine Regel
## (Regel 5), Zeit und Leben kommen als Parameter. Zustand eines Laufs oder Kampfs.

## Das Fenster für „je Sekunde“ in Millisekunden (kein Spielwert).
const WINDOW_MS: float = 1000.0

var _cast_count: int = 0
var _storm_times_ms: Array[float] = []


## Sperrfeuer: Ist der nächste Wurf der n-te?
func is_next_barrage(words: RuneWordShape) -> bool:
	return words.barrage_every > 0 and (_cast_count + 1) % words.barrage_every == 0


## Ein Wurf des Hauptzaubers.
func count_cast() -> void:
	_cast_count += 1


## Die Werte des nächsten Wurfs im Dungeon bei diesem Anteil des Lebens (0 bis 1): Herzfeuer mehr
## Schaden, Sperrfeuer mehr Geschosse. Ohne Wort dieselben Werte.
func adapt_ability_stats(
	stats: EffectiveAbilityStats, life_fraction: float
) -> EffectiveAbilityStats:
	var words := stats.rune_words
	var heart_factor := words.get_heart_factor(life_fraction)
	var is_barrage := is_next_barrage(words)
	if heart_factor == 1.0 and not is_barrage:
		return stats
	var adapted := stats.with_damage_factor(heart_factor)
	if is_barrage:
		adapted.projectiles = multiply_plans(
			stats.projectiles, words.barrage_factor, words.barrage_spread_deg
		)
	return adapted


## Wie `adapt_ability_stats` im Boss-Kampf mit den Wörtern `words` des Zaubers; Sperrfeuer setzt
## `SpellCombatStats.projectile_factor` (`BossFireballVolley` vervielfacht die Schüsse).
func adapt_combat_stats(
	stats: SpellCombatStats, words: RuneWordShape, life_fraction: float
) -> SpellCombatStats:
	var heart_factor := words.get_heart_factor(life_fraction)
	var is_barrage := is_next_barrage(words)
	if heart_factor == 1.0 and not is_barrage:
		return stats
	var adapted := stats.with_damage_factor(heart_factor)
	if is_barrage:
		adapted.projectile_factor = words.barrage_factor
	return adapted


## Gewitterzelle: Darf zur Zeit `now_ms` ein Blitz springen? Dann zählt er für die Obergrenze.
func take_storm_bolt(words: RuneWordShape, now_ms: float) -> bool:
	if words.storm_damage_percent <= 0.0:
		return false
	while not _storm_times_ms.is_empty() and _storm_times_ms[0] <= now_ms - WINDOW_MS:
		_storm_times_ms.pop_front()
	if _storm_times_ms.size() >= words.storm_per_second:
		return false
	_storm_times_ms.append(now_ms)
	return true


## Sperrfeuer: die Schüsse `plans` `factor`-mal; jede zusätzliche Runde fliegt um `spread_deg`
## gedreht neben ihrem Vorbild (abwechselnd rechts und links, mit jeder zweiten Runde weiter).
static func multiply_plans(
	plans: Array[AbilityProjectilePlan], factor: int, spread_deg: float
) -> Array[AbilityProjectilePlan]:
	var multiplied: Array[AbilityProjectilePlan] = plans.duplicate()
	for round_index in range(1, factor):
		var side := 1.0 if round_index % 2 == 1 else -1.0
		var offset := spread_deg * ceili(round_index / 2.0) * side
		for plan in plans:
			multiplied.append(
				AbilityProjectilePlan.create(
					plan.angle_offset_deg + offset,
					plan.damage_multiplier,
					plan.delay_ms,
					plan.is_ring
				)
			)
	return multiplied
