class_name NoScalingCurve
extends ScalingCurve
## Keine Skalierung (`mode: 'none'`): Der Multiplikator ist immer 1.


func _compute(_x: float) -> float:
	return 1.0
