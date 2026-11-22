class_name MeteorShowerStats
extends RefCounted
## Die effektiven Werte des Meteorschauers (`MeteorShowerEffectiveStats` und
## `computeMeteorShowerStats` in computeMeteorShowerStats.ts in TheIdle): Charakterwerte und die
## gewählten Upgrades auf die Config angewendet, eine reine Rechnung ohne Szene und Zeit (Regel 5).
## Die Config bleibt immer der Ausgangswert beim Freischalten; die Upgrades wirken als zusätzliche
## Stapel und Prozentsätze darauf. Nach `compute` wird das Objekt nie verändert.

## Schaden eines Meteors (vor Krit).
var damage_per_strike: float
## Zeit zwischen zwei neuen Meteor-Spawns in Millisekunden, nie unter 0.
var spawn_interval_ms: float
## Einschlagsradius in Einheiten (Basisradius mal 1 plus die Summe der Radius-Zuschläge).
var radius_px: float
## Wie viele Meteore jedes Mal mitfallen, wenn ein neuer fällig ist: `strikes_per_spawn` der Config
## plus die zusätzlichen Meteore aus den Stufen des Meteorschauers.
var strikes_per_spawn: int
## Chance auf einen kritischen Treffer (aus den Charakterwerten).
var crit_chance: float
## Faktor eines kritischen Treffers (aus den Charakterwerten).
var crit_damage: float


static func compute(
	config: MeteorShowerConfig,
	character_stats: AbilityCharacterStats,
	applied_effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null
) -> MeteorShowerStats:
	var tally := AbilityEffectTally.from_effects(applied_effects, limits)

	var base_damage_per_strike := (
		config.base_damage_factor
		* character_stats.attack_damage_baseline
		* character_stats.get_damage_scale()
	)

	var stats := MeteorShowerStats.new()
	stats.damage_per_strike = (
		base_damage_per_strike
		* (1.0 + (tally.meteor_damage_bonus_percent + tally.damage_bonus_percent) / 100.0)
	)
	stats.spawn_interval_ms = maxf(
		0.0,
		(
			Cooldown.calculate_cooldown_ms(
				config.spawn_interval_ms / 1000.0, character_stats.cooldown_reduction
			)
			* tally.cooldown_multiplier
		)
	)
	stats.radius_px = (
		config.radius_px
		* (1.0 + (tally.meteor_radius_bonus_percent + tally.area_bonus_percent) / 100.0)
	)
	stats.strikes_per_spawn = config.strikes_per_spawn + tally.meteor_extra_strikes
	stats.crit_chance = character_stats.crit_chance
	stats.crit_damage = character_stats.crit_damage
	return stats
