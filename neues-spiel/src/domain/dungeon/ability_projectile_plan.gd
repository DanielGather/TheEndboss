class_name AbilityProjectilePlan
extends RefCounted
## Ein einzelner Schuss einer Aktivierung (`AbilityProjectilePlan` in abilityTypes.ts in TheIdle):
## der Standard-Schuss oder ein Projektil, das "Doppelschuss" oder "Feuerring" hinzufügt. Nach
## `create` wird das Objekt nie verändert.

## Winkel relativ zur Zielrichtung in Grad (0 = geradeaus).
var angle_offset_deg: float
## Schaden relativ zu `EffectiveAbilityStats.damage_per_hit`; 1 = gleicher Schaden.
var damage_multiplier: float


static func create(offset_deg: float, multiplier: float) -> AbilityProjectilePlan:
	var plan := AbilityProjectilePlan.new()
	plan.angle_offset_deg = offset_deg
	plan.damage_multiplier = multiplier
	return plan
