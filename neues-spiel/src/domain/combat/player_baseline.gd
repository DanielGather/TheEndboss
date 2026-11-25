class_name PlayerBaseline
extends RefCounted
## Die Figur ohne Ausrüstung, mit der ein Boss seine Schaffbarkeit nachrechnet (PRD
## Boss3_Seelenhirte, Abschnitt 12): Tempo aus den Grundwerten der `CharacterConfig`, dazu Radius,
## Sprungweite von Blink, Abklingzeit des Feuerballs und die Größe der Arena. Nach `create` nie
## verändert.

## Lauftempo ohne Ausrüstung in Einheiten pro Sekunde.
var move_speed: float
## Radius der Hitbox der Figur.
var player_radius: float
## Sprungweite von Blink.
var blink_distance: float
## Basis-Abklingzeit des Feuerballs in Sekunden.
var fireball_cooldown_s: float
## Schaden pro Sekunde ohne Ausrüstung (nur mit `from_configs`, sonst 0).
var damage_per_second: float = 0.0
## Größe der Arena.
var arena_size: Vector2


static func create(
	speed: float, radius: float, blink: float, fireball_cooldown: float, size: Vector2
) -> PlayerBaseline:
	var baseline := PlayerBaseline.new()
	baseline.move_speed = speed
	baseline.player_radius = radius
	baseline.blink_distance = blink
	baseline.fireball_cooldown_s = fireball_cooldown
	baseline.arena_size = size
	return baseline


## Die Grundwerte aus den Configs (`default_value` der Bereiche) und den Werten der Arena.
static func from_configs(
	character_config: CharacterConfig,
	fireball_base_cooldown_s: float,
	blink_distance: float,
	player_radius: float,
	arena_size: Vector2
) -> PlayerBaseline:
	var baseline := create(
		character_config.move_speed.default_value,
		player_radius,
		blink_distance,
		fireball_base_cooldown_s,
		arena_size
	)
	baseline.damage_per_second = PlayerCombatProfile.compute_base_damage_per_second(
		character_config, fireball_base_cooldown_s
	)
	return baseline
