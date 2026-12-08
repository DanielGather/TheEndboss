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
## Vorwarnzeit eines Meteors in Millisekunden (`warning_duration_ms` der Config, Wandlungen
## verlängern sie).
var warning_duration_ms: float
## Wie weit ein Einschlag die Getroffenen vom Einschlagspunkt wegstößt, in Einheiten; 0 = gar nicht.
var knockback_px: float = 0.0
## Zielt jeder Meteor auf die dichteste Gegnergruppe statt auf eine zufällige Stelle?
var targets_densest_group: bool = false
## Der Sternenregen, wenn gewählt: Raster statt einzelner Meteore; sonst `null`.
var starfall: MeteorStarfallEffect = null
## Faktor auf die Deckkraft der Warnkreise (Sternenregen: blasser), 1 = unverändert.
var warning_alpha_scale: float = 1.0
## Der Glutkrater, wenn gewählt: Lavafelder an den Einschlägen; sonst `null`.
var ember_crater: MeteorEmberCraterEffect = null
## Schaden eines Meteors vor dem Preis des Glutkraters; das Maß für die Takte des Lavafelds.
var lava_hit_damage: float = 0.0
## Fallen die Meteore in einem Ring um die Figur (Weltenbrand)? Innen- und Außenradius in
## Einheiten; Außenradius 0 = wie üblich im Spawn-Bereich.
var spawn_ring_inner_px: float = 0.0
var spawn_ring_outer_px: float = 0.0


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
	# Ein Topf mit den Prozenten der Ausrüstung (PRD Schadensrechnung wie in PoE).
	var damage_percent := (
		tally.meteor_damage_bonus_percent
		+ tally.damage_bonus_percent
		+ character_stats.attack_increased_percent
	)
	stats.damage_per_strike = (
		base_damage_per_strike
		* (1.0 + damage_percent / 100.0)
		* tally.more_damage_factor
		* tally.trade_shape.get_crit_focus_factor(character_stats.crit_chance)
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
		* character_stats.get_area_factor(
			tally.meteor_radius_bonus_percent + tally.area_bonus_percent
		)
	)
	stats.strikes_per_spawn = config.strikes_per_spawn + tally.meteor_extra_strikes
	stats.crit_chance = tally.trade_shape.get_focused_crit_chance(character_stats.crit_chance)
	stats.crit_damage = character_stats.crit_damage
	stats.warning_duration_ms = config.warning_duration_ms
	if tally.meteor_worldbreaker != null:
		_apply_worldbreaker(stats, tally.meteor_worldbreaker)
	if tally.meteor_starfall != null:
		stats.starfall = tally.meteor_starfall
		stats.damage_per_strike *= tally.meteor_starfall.damage_multiplier
		stats.spawn_interval_ms *= tally.meteor_starfall.interval_multiplier
		stats.warning_alpha_scale = tally.meteor_starfall.warning_alpha_multiplier
	if tally.meteor_ember_crater != null:
		stats.ember_crater = tally.meteor_ember_crater
		stats.lava_hit_damage = stats.damage_per_strike
		stats.damage_per_strike *= tally.meteor_ember_crater.impact_damage_multiplier
	return stats


## Weltenbrecher: ein Meteor mit dem Schaden aller, größer, seltener, länger angekündigt.
static func _apply_worldbreaker(
	stats: MeteorShowerStats, worldbreaker: MeteorWorldbreakerEffect
) -> void:
	stats.damage_per_strike *= stats.strikes_per_spawn * worldbreaker.damage_factor
	stats.strikes_per_spawn = 1
	stats.radius_px *= worldbreaker.radius_multiplier
	stats.spawn_interval_ms *= worldbreaker.interval_multiplier
	stats.warning_duration_ms *= worldbreaker.warning_multiplier
	stats.knockback_px = worldbreaker.knockback_px
	stats.targets_densest_group = true
