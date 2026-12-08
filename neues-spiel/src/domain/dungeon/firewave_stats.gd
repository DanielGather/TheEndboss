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
## Wie weit ein Puls die Getroffenen wegstößt (Druckwelle), 0 = gar nicht.
var knockback_px: float = 0.0
## Der Nachhall, wenn gewählt (die Welle läuft zurück und trifft noch einmal); sonst `null`.
var echo: FirewaveEchoEffect = null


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
		* (1.0 + (tally.damage_bonus_percent + character_stats.attack_increased_percent) / 100.0)
		* tally.more_damage_factor
		* tally.trade_shape.get_crit_focus_factor(character_stats.crit_chance)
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
	stats.radius_px = config.radius_px * character_stats.get_area_factor(tally.area_bonus_percent)
	stats.crit_chance = tally.trade_shape.get_focused_crit_chance(character_stats.crit_chance)
	stats.crit_damage = character_stats.crit_damage
	_apply_transformations(stats, tally)
	return stats


## Die Wandlungen der Feuerwelle (PRD Fähigkeiten-Wandlung 4.2): Faktoren auf die Werte von oben.
static func _apply_transformations(stats: FirewaveStats, tally: AbilityEffectTally) -> void:
	if tally.firewave_shockwave != null:
		stats.damage_per_pulse *= tally.firewave_shockwave.damage_multiplier
		stats.knockback_px = tally.firewave_shockwave.knockback_px
	if tally.firewave_echo != null:
		stats.cooldown_ms *= tally.firewave_echo.interval_multiplier
		stats.echo = tally.firewave_echo
	if tally.firewave_heartbeat != null:
		stats.cooldown_ms *= tally.firewave_heartbeat.interval_multiplier
		stats.radius_px *= tally.firewave_heartbeat.radius_multiplier
		stats.damage_per_pulse *= tally.firewave_heartbeat.damage_multiplier
