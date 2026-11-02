class_name MageEnemyDef
extends EnemyDef
## Ein Magier (`archetype: "mage"` in enemyTypes.ts in TheIdle): hält Abstand zur Figur und feuert
## einen Laser-Strahl mit Vorwarnung. Beispiel: der Kultist (`cultist_mage`, Sprites "Ghostfire").

@export_group("Verhalten")
## Abstand, den der Gegner zur Figur zu halten versucht, in Einheiten (größer als 0). Referenzwert
## (preferredRangePx): 700.
@export var preferred_range_px: float = 0.0

@export_group("Laser")
## Schaden je Treffer des Strahls (größer als 0). Referenzwert (laserDamage): 4.
@export var laser_damage: float = 0.0
## Wie lange der Strahl aktiv ist, in Sekunden (größer als 0). Referenzwert (laserDurationSec): 2.5.
@export var laser_duration_sec: float = 0.0
## Länge des Strahls in Einheiten (größer als 0). Referenzwert (laserLengthPx): 900.
@export var laser_length_px: float = 0.0
## Breite des Strahls (der Schadenszone) in Einheiten (größer als 0). Referenzwert (laserWidthPx):
## 12.
@export var laser_width_px: float = 0.0
## Vorwarnzeit vor dem Strahl in Millisekunden (größer als 0). Referenzwert (laserTelegraphMs): 500.
@export var laser_telegraph_ms: float = 0.0
## Pause nach dem Strahl bis zum nächsten in Millisekunden (größer als 0). Referenzwert
## (laserCooldownMs): 1500.
@export var laser_cooldown_ms: float = 0.0
## Zeit zwischen zwei Treffern, während der Strahl aktiv ist, in Millisekunden (größer als 0): kein
## Dauerschaden pro Frame, sondern in sinnvollen Intervallen (PRD 6.1). Nicht die Pause nach dem
## Strahl (`laser_cooldown_ms`). Referenzwert (laserHitIntervalMs): 400.
@export var laser_hit_interval_ms: float = 0.0

@export_group("Wirkung auf die Figur")
## Die Heilungsreduktion, die jeder Schadenstreffer des Strahls auslöst (Geisterbrand). Leer =
## keine.
@export var on_hit_debuff: HealingReductionDef = null

@export_group("Sprites")
## Die Sprites (Schweben, Cast, Tod, Strahl).
@export var sprite: MageSpriteDef


func get_hit_damage() -> float:
	return laser_damage


func get_archetype() -> Archetype:
	return Archetype.MAGE


func get_sprite() -> EnemySpriteDef:
	return sprite


func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy:
	return MageDungeonEnemy.create(enemy_id, self, position, walk_start_ms)


func _scale_in_place(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> void:
	super(multipliers, limits)
	laser_damage *= multipliers.damage
	laser_duration_sec *= multipliers.laser_duration
	laser_length_px *= multipliers.laser_length
	laser_width_px *= multipliers.laser_width
	preferred_range_px *= multipliers.preferred_range
	laser_cooldown_ms = maxf(
		laser_cooldown_ms / multipliers.attack_speed, limits.attack_cooldown_ms_min
	)
	laser_telegraph_ms = maxf(laser_telegraph_ms, limits.laser_telegraph_ms_min)


func validate() -> Array[String]:
	var problems := super.validate()
	for property_name: String in [
		"preferred_range_px",
		"laser_damage",
		"laser_duration_sec",
		"laser_length_px",
		"laser_width_px",
		"laser_telegraph_ms",
		"laser_cooldown_ms",
		"laser_hit_interval_ms",
	]:
		var property_value: float = get(property_name)
		problems.append_array(ConfigChecks.find_positive_problems(property_name, property_value))
	return problems
