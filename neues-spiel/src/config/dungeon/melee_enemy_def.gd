class_name MeleeEnemyDef
extends EnemyDef
## Ein Nahkämpfer (`archetype: "melee"` in enemyTypes.ts in TheIdle): läuft auf die Figur zu und
## macht bei Kontakt Schaden mit eigener Abklingzeit. Beispiel: das Skelett (`skeleton_melee`).

## Wie der Treffer am Spieler aussieht (`meleeVisualEffect.type`). `UNSET` ist der Ausgangswert
## einer neuen Resource und ungültig.
enum HitEffect {
	UNSET,
	## Ein Schnitt.
	SLASH,
	## Ein Aufblitzen.
	FLASH,
}

@export_group("Kontakt")
## Schaden je Treffer bei Kontakt (größer als 0). Referenzwert des Skeletts (contactDamage): 8.
@export var contact_damage: float = 0.0
## Zeit zwischen zwei Kontakt-Treffern in Millisekunden (größer als 0). Referenzwert des Skeletts
## (contactDamageCooldownMs): 800.
@export var contact_damage_cooldown_ms: float = 0.0

@export_group("Trefferbild")
## Wie der Treffer am Spieler aussieht. Referenzwert des Skeletts (meleeVisualEffect.type):
## `SLASH`.
@export var hit_effect: HitEffect = HitEffect.UNSET
## Wie lange das Trefferbild zu sehen ist in Millisekunden (größer als 0). Referenzwert des
## Skeletts (meleeVisualEffect.durationMs): 150.
@export var hit_effect_duration_ms: float = 0.0

@export_group("Sprites")
## Die Sprites (Walk, Angriff, Tod) und der Zeitpunkt des Schadens im Schlag.
@export var sprite: MeleeSpriteDef


func get_hit_damage() -> float:
	return contact_damage


func get_archetype() -> Archetype:
	return Archetype.MELEE


func get_sprite() -> EnemySpriteDef:
	return sprite


func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy:
	return MeleeDungeonEnemy.create(enemy_id, self, position, walk_start_ms)


func _scale_in_place(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> void:
	super(multipliers, limits)
	contact_damage *= multipliers.damage
	contact_damage_cooldown_ms = maxf(
		contact_damage_cooldown_ms / multipliers.attack_speed, limits.attack_cooldown_ms_min
	)


func validate() -> Array[String]:
	var problems := super.validate()
	problems.append_array(ConfigChecks.find_positive_problems("contact_damage", contact_damage))
	problems.append_array(
		ConfigChecks.find_positive_problems(
			"contact_damage_cooldown_ms", contact_damage_cooldown_ms
		)
	)
	if hit_effect == HitEffect.UNSET:
		problems.append("hit_effect fehlt.")
	problems.append_array(
		ConfigChecks.find_positive_problems("hit_effect_duration_ms", hit_effect_duration_ms)
	)
	return problems
