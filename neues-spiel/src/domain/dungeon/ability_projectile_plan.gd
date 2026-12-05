class_name AbilityProjectilePlan
extends RefCounted
## Ein einzelner Schuss einer Aktivierung (`AbilityProjectilePlan` in abilityTypes.ts in TheIdle):
## der Standard-Schuss oder ein Projektil, das "Doppelschuss" oder "Feuerring" hinzufügt. Nach
## `create` wird das Objekt nie verändert.

## Winkel relativ zur Zielrichtung in Grad (0 = geradeaus).
var angle_offset_deg: float
## Schaden relativ zu `EffectiveAbilityStats.damage_per_hit`; 1 = gleicher Schaden.
var damage_multiplier: float
## Wie viel später als der Standard-Schuss dieses Projektil startet, in Millisekunden (0 = zugleich;
## neu, Stabeigenschaft Brennglas).
var delay_ms: float
## Ein Geschoss des Feuerrings? (Runenwort Sonnenrad: es fliegt eine Spirale.)
var is_ring: bool = false


static func create(
	offset_deg: float, multiplier: float, start_delay_ms: float = 0.0, ring: bool = false
) -> AbilityProjectilePlan:
	var plan := AbilityProjectilePlan.new()
	plan.angle_offset_deg = offset_deg
	plan.damage_multiplier = multiplier
	plan.delay_ms = start_delay_ms
	plan.is_ring = ring
	return plan
