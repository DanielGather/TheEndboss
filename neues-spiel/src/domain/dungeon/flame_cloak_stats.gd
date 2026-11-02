class_name FlameCloakStats
extends RefCounted
## Die effektiven Werte des Flammenmantels (`FlameCloakEffectiveStats` und
## `computeFlameCloakStats` in computeFlameCloakStats.ts in TheIdle): Charakterwerte und die
## gewählten "größerer Radius"-Upgrades auf die Config angewendet, eine reine Rechnung ohne Szene
## und Zeit (Regel 5). Nach `compute` wird das Objekt nie verändert.

## Schaden je Tick (vor Krit).
var damage_per_tick: float
## Zeit zwischen zwei Ticks in Millisekunden, nie unter 0.
var tick_interval_ms: float
## Radius der Aura in Einheiten (Basisradius mal 1 plus die Summe der Radius-Zuschläge).
var radius_px: float
## Chance auf einen kritischen Treffer (aus den Charakterwerten).
var crit_chance: float
## Faktor eines kritischen Treffers (aus den Charakterwerten).
var crit_damage: float


static func compute(
	config: FlameCloakConfig,
	character_stats: AbilityCharacterStats,
	applied_effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null
) -> FlameCloakStats:
	var tally := AbilityEffectTally.from_effects(applied_effects, limits)

	var stats := FlameCloakStats.new()
	stats.damage_per_tick = (
		config.base_damage_per_tick_factor
		* character_stats.attack_damage_baseline
		* character_stats.get_damage_scale()
		* (1.0 + tally.damage_bonus_percent / 100.0)
	)
	stats.tick_interval_ms = maxf(
		0.0,
		(
			Cooldown.calculate_cooldown_ms(
				config.base_tick_interval_ms / 1000.0, character_stats.cooldown_reduction
			)
			* tally.cooldown_multiplier
		)
	)
	stats.radius_px = (
		config.radius_px
		* (1.0 + (tally.flame_cloak_radius_bonus_percent + tally.area_bonus_percent) / 100.0)
	)
	stats.crit_chance = character_stats.crit_chance
	stats.crit_damage = character_stats.crit_damage
	return stats
