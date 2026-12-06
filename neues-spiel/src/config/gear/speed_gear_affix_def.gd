class_name SpeedGearAffixDef
extends GearAffixDef
## Ein Affix, der etwas schneller macht: Geschosse fliegen schneller (`ProjectileSpeedBonusEffect`)
## oder Auren ticken schneller (`AuraTickSpeedEffect`). Die Bereiche stehen in Prozent (4 = 4 %) und
## bleiben wie die Effekte bei höchstens 100.

## Was schneller wird.
enum Kind { PROJECTILE_SPEED, AURA_TICK_SPEED }

## Der größte Wert, den die Effekte annehmen.
const MAX_PERCENT: float = 100.0

@export_group("Tempo")
## Was dieser Affix schneller macht.
@export var kind: Kind = Kind.PROJECTILE_SPEED


func get_value_limit() -> float:
	return MAX_PERCENT
