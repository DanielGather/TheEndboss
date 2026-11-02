class_name RangedEnemyDef
extends EnemyDef
## Ein Fernkämpfer (`archetype: "ranged"` in enemyTypes.ts in TheIdle): hält Abstand zur Figur und
## schießt Pfeile. Beispiel: der Skelett-Schütze (`goblin_ranged`).

@export_group("Pfeil")
## Schaden eines Pfeils (größer als 0). Referenzwert des Schützen (arrowDamage): 6.
@export var arrow_damage: float = 0.0
## Fluggeschwindigkeit des Pfeils in Einheiten pro Sekunde (größer als 0). Referenzwert
## (arrowSpeedPx): 280.
@export var arrow_speed_px: float = 0.0

@export_group("Verhalten")
## Abstand, den der Gegner zur Figur zu halten versucht, in Einheiten (größer als 0). Referenzwert
## (preferredRangePx): 850.
@export var preferred_range_px: float = 0.0
## Zeit zwischen zwei Schüssen in Millisekunden (größer als 0). Referenzwert (attackCooldownMs):
## 3000.
@export var attack_cooldown_ms: float = 0.0

@export_group("Sprites")
## Die Sprites (Walk, Angriff, Tod, Pfeil) und der Zeitpunkt des Schusses.
@export var sprite: RangedSpriteDef


func get_hit_damage() -> float:
	return arrow_damage


func get_archetype() -> Archetype:
	return Archetype.RANGED


func get_sprite() -> EnemySpriteDef:
	return sprite


func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy:
	return RangedDungeonEnemy.create(enemy_id, self, position, walk_start_ms)


func _scale_in_place(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> void:
	super(multipliers, limits)
	arrow_damage *= multipliers.damage
	preferred_range_px *= multipliers.preferred_range
	arrow_speed_px = minf(
		arrow_speed_px * multipliers.projectile_speed, limits.projectile_speed_px_max
	)
	attack_cooldown_ms = maxf(
		attack_cooldown_ms / multipliers.attack_speed, limits.attack_cooldown_ms_min
	)


func validate() -> Array[String]:
	var problems := super.validate()
	problems.append_array(ConfigChecks.find_positive_problems("arrow_damage", arrow_damage))
	problems.append_array(ConfigChecks.find_positive_problems("arrow_speed_px", arrow_speed_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("preferred_range_px", preferred_range_px)
	)
	problems.append_array(
		ConfigChecks.find_positive_problems("attack_cooldown_ms", attack_cooldown_ms)
	)
	return problems
