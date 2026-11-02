class_name FirewaveStats
extends RefCounted
## Die effektiven Werte der Feuerwelle (`FirewaveEffectiveStats` und `computeFirewaveStats` in
## computeFirewaveStats.ts in TheIdle): Charakterwerte auf die Config angewendet, eine reine
## Rechnung ohne Szene und Zeit (Regel 5), analog `AbilityStats`. Nach `compute` wird das Objekt
## nie verändert.

## Schaden eines Pulses (vor Krit).
var damage_per_pulse: float
## Zeit zwischen zwei Pulsen in Millisekunden, nie unter 0.
var cooldown_ms: float
## Reichweite des Pulses in Einheiten.
var radius_px: float
## Chance auf einen kritischen Treffer (aus den Charakterwerten).
var crit_chance: float
## Faktor eines kritischen Treffers (aus den Charakterwerten).
var crit_damage: float


static func compute(
	config: FirewaveConfig,
	character_stats: AbilityCharacterStats,
	applied_effects: Array[AbilityUpgradeEffect] = [],
	limits: UpgradeLimits = null
) -> FirewaveStats:
	var tally := AbilityEffectTally.from_effects(applied_effects, limits)
	var stats := FirewaveStats.new()
	stats.damage_per_pulse = (
		config.base_damage_factor
		* character_stats.attack_damage_baseline
		* character_stats.get_damage_scale()
		* (1.0 + tally.damage_bonus_percent / 100.0)
	)
	stats.cooldown_ms = maxf(
		0.0,
		(
			Cooldown.calculate_cooldown_ms(
				config.base_cooldown_ms / 1000.0, character_stats.cooldown_reduction
			)
			* tally.cooldown_multiplier
		)
	)
	stats.radius_px = config.radius_px * (1.0 + tally.area_bonus_percent / 100.0)
	stats.crit_chance = character_stats.crit_chance
	stats.crit_damage = character_stats.crit_damage
	return stats
