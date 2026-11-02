class_name EnemyStatMultipliers
extends RefCounted
## Die Multiplikatoren der Gegnerwerte für eine Stufe und eine Laufzeit (PRD_Dungeon_Skalierung
## 6.2): je Wert Stufen-Kurve mal Zeit-Kurve. Elite, Affixe, Modifikatoren und Overtime kommen mit
## ihren PRD-Schritten dazu. Angewendet werden sie von `EnemyDef.scaled`. Reine Funktion (Regel 5),
## nach `create` nie verändert.

## Leben.
var hp: float = 1.0
## Schaden (Kontakt, Pfeil, Laser).
var damage: float = 1.0
## Lauftempo.
var move_speed: float = 1.0
## Angriffstempo: größer als 1 = kürzere Abklingzeiten.
var attack_speed: float = 1.0
## Geschosstempo.
var projectile_speed: float = 1.0
## EXP-Belohnung.
var xp_reward: float = 1.0
## Dauer des Laser-Strahls (nur Modifikatoren).
var laser_duration: float = 1.0
## Länge des Laser-Strahls (nur Modifikatoren).
var laser_length: float = 1.0
## Breite des Laser-Strahls (nur Modifikatoren).
var laser_width: float = 1.0
## Abstand, den Schützen und Magier zur Figur halten (nur Modifikatoren).
var preferred_range: float = 1.0


## `elite` (sonst `null`) zusätzlich die Elite-Multiplikatoren für Leben, Schaden und EXP, mit
## `affixes` deren Faktoren. Auf Stufe 1 in Minute 0 sind alle 1, solange die Kurven bei 0 den
## Wert 1 haben.
static func compute(
	scaling: EnemyScalingConfig,
	tier: int,
	minutes: float,
	elite: EliteMultipliers = null,
	affixes: Array[AffixDef] = []
) -> EnemyStatMultipliers:
	var multipliers := EnemyStatMultipliers.new()
	multipliers.hp = _combine(scaling.hp, tier, minutes)
	multipliers.damage = _combine(scaling.damage, tier, minutes)
	multipliers.move_speed = _combine(scaling.move_speed, tier, minutes)
	multipliers.attack_speed = _combine(scaling.attack_speed, tier, minutes)
	multipliers.projectile_speed = _combine(scaling.projectile_speed, tier, minutes)
	multipliers.xp_reward = _combine(scaling.xp_reward, tier, minutes)
	if elite != null:
		multipliers.hp *= elite.hp
		multipliers.damage *= elite.damage
		multipliers.xp_reward *= elite.xp_reward
	for affix in affixes:
		affix.effect.modify_multipliers(multipliers)
	return multipliers


static func _combine(stat_scaling: StatScaling, tier: int, minutes: float) -> float:
	return stat_scaling.get_tier_multiplier(tier) * stat_scaling.get_minute_multiplier(minutes)
