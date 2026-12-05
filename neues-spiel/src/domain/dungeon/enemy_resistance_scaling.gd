class_name EnemyResistanceScaling
extends RefCounted
## Die Resistenzen eines Gegners beim Spawnen (PRD Elemente und Zustände 5.1): Ab
## `resistance_start_tier` wächst jede positive Resistenz des Gegnertyps je Stufe um
## `resistance_per_tier_percent` (die Startstufe gibt den ersten Zuschlag), ein Elite multipliziert
## danach mit `resistance_factor`, das Ergebnis ist höchstens `resistance_cap_percent`. Schwächen
## und Werte von 0 bleiben, wie sie sind (Annahme A2). Reine Funktion (Regel 5).


## Die Resistenzen für `tier`, als Elite mit `elite` (sonst `null`). Gibt ein neues Objekt zurück,
## `base` bleibt unverändert; ohne `base` `null` (alles 0).
static func resolve(
	base: ElementResistances, scaling: EnemyScalingConfig, tier: int, elite: EliteMultipliers
) -> ElementResistances:
	if base == null:
		return null
	return ElementResistances.create(
		_scale_percent(base.fire_percent, scaling, tier, elite),
		_scale_percent(base.frost_percent, scaling, tier, elite),
		_scale_percent(base.lightning_percent, scaling, tier, elite)
	)


static func _scale_percent(
	base_percent: float, scaling: EnemyScalingConfig, tier: int, elite: EliteMultipliers
) -> float:
	if base_percent <= 0.0:
		return base_percent
	var tier_steps := maxi(0, tier - scaling.resistance_start_tier + 1)
	var percent := base_percent + tier_steps * scaling.resistance_per_tier_percent
	if elite != null:
		percent *= elite.resistance_factor
	return minf(percent, scaling.resistance_cap_percent)
