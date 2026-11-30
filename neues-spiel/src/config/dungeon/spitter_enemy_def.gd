class_name SpitterEnemyDef
extends EnemyDef
## Ein Spucker (Seuchen-Ghul, Wunsch von Daniel vom 29.11.2026; neu, ohne Vorbild in TheIdle): hält
## Abstand wie der Schütze, bleibt zum Spucken stehen und spuckt in Reichweite einen Schleimklumpen
## im Bogen zu der Stelle, an der die Figur beim Spucken steht. Ein Volltreffer macht Schaden;
## wo der Klumpen landet, bleibt eine Giftpfütze liegen, die Schaden macht, solange die Figur
## darin steht (mehrere Pfützen addieren sich). Eigene Art, nicht Teil des Elite-Affix-Systems:
## Er wird nie zum Elite.

@export_group("Spucken")
## Ab diesem Abstand zur Figur (Welt-Einheiten, vom Maul) beginnt er zu spucken.
@export var spit_range_px: float = 0.0
## Abstand, den er zur Figur zu halten versucht (Welt-Einheiten, wie beim Schützen).
@export var preferred_range_px: float = 0.0
## Zeit zwischen zwei Spuckern in Millisekunden; nach dem Spawnen wartet er sie einmal ab.
@export var attack_cooldown_ms: float = 0.0

@export_group("Klumpen")
## Schaden eines Volltreffers.
@export var glob_damage: float = 0.0
## Flugzeit des Klumpens vom Maul bis zur Landung in Millisekunden.
@export var glob_flight_ms: float = 0.0
## Höhe des Bogens im Scheitel in Welt-Einheiten (nur Anblick, getroffen wird beim Landen).
@export var glob_arc_height_px: float = 0.0
## Radius des Volltreffers beim Landen in Welt-Einheiten (zusätzlich zum Radius der Figur).
@export var glob_hit_radius_px: float = 0.0

@export_group("Pfütze")
## Radius der Giftpfütze in Welt-Einheiten; getroffen, wenn der Kreis der Figur sie berührt.
@export var puddle_radius_px: float = 0.0
## Wie lange die Pfütze liegt, in Millisekunden.
@export var puddle_duration_ms: float = 0.0
## Schaden pro Sekunde, solange die Figur in der Pfütze steht.
@export var puddle_damage_per_second: float = 0.0
## Takt, in dem die Pfütze ihren Schaden abrechnet, in Millisekunden.
@export var puddle_tick_ms: float = 0.0

@export_group("Sprites")
## Walk, Spucken, Tod, Spuckbild und Maul.
@export var sprite: SpitterSpriteDef
## Aussehen von Klumpen, Spritzer und Pfütze.
@export var slime_visuals: SlimeVisualConfig


func get_hit_damage() -> float:
	return glob_damage


func get_archetype() -> Archetype:
	return Archetype.SPITTER


func get_sprite() -> EnemySpriteDef:
	return sprite


func can_become_elite() -> bool:
	return false


func spawn_enemy(enemy_id: int, position: Vector2, walk_start_ms: float) -> DungeonEnemy:
	return SpitterDungeonEnemy.create(enemy_id, self, position, walk_start_ms)


func _scale_in_place(multipliers: EnemyStatMultipliers, limits: EnemyScalingLimits) -> void:
	super(multipliers, limits)
	glob_damage *= multipliers.damage
	puddle_damage_per_second *= multipliers.damage
	preferred_range_px *= multipliers.preferred_range
	attack_cooldown_ms = maxf(
		attack_cooldown_ms / multipliers.attack_speed, limits.attack_cooldown_ms_min
	)


func validate() -> Array[String]:
	var problems := super.validate()
	for field: String in [
		"spit_range_px",
		"preferred_range_px",
		"attack_cooldown_ms",
		"glob_damage",
		"glob_flight_ms",
		"glob_hit_radius_px",
		"puddle_radius_px",
		"puddle_duration_ms",
		"puddle_damage_per_second",
		"puddle_tick_ms",
	]:
		problems.append_array(ConfigChecks.find_positive_problems(field, get(field)))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("glob_arc_height_px", glob_arc_height_px)
	)
	if sprite == null:
		problems.append("sprite fehlt.")
	else:
		for sprite_problem in sprite.validate():
			problems.append("sprite: %s" % sprite_problem)
	if slime_visuals == null:
		problems.append("slime_visuals fehlt.")
	else:
		for visual_problem in slime_visuals.validate():
			problems.append("slime_visuals: %s" % visual_problem)
	return problems
