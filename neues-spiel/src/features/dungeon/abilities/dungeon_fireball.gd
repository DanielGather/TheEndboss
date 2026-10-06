class_name DungeonFireball
extends Node2D
## Die Feuerbälle der Spielfigur im Dungeon (`AbilityController.ts` in TheIdle, ohne die Zielwahl):
## Sie fliegen, treffen in der Menge der Gegner (`FireballFlight.strike_crowd`: erster berührter
## Gegner, Durchschlag, Explosion) und schlagen ein. Wiederverwendet aus dem Boss-Kampf (7b): Flug
## und Wurf (`FireballFlight`, `FireballDamage`), Aussehen (`FireballProjectile`, `FireballImpact`,
## `FireballSpriteConfig`), Trefferradius und Rand (`FireballConfig`); kein zweiter Feuerball.
##
## Wann und wohin geschossen wird, entscheidet `FireballAutoCast`, die Salve baut `FireballVolley`;
## die Welt übergibt sie hier (`launch_volley`). `advance` gibt die Treffer zurück, was sie
## anrichten (Schaden, Lebensraub, Schadenszahl), entscheidet die Welt (Call down, signal up per
## Rückgabe). Der Einschlag wird nur am letzten Treffer gezeigt (`impact.playOnPierce` aus) und am
## Rand der Welt bei einem Fehlschuss.

## Trefferradius und Rand der Welt.
@export var fireball_config: FireballConfig
## Flug- und Einschlag-Clips, Größe und Drehpunkt.
@export var sprite_config: FireballSpriteConfig
## Die Szene eines Geschosses (`FireballProjectile`).
@export var projectile_scene: PackedScene
## Die Szene eines Einschlags (`FireballImpact`).
@export var impact_scene: PackedScene

var _sprite_frames: SpriteFrames = null
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false


func _ready() -> void:
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)


## Zeigt die Feuerbälle eines Schusses (alle an der Stabspitze, je mit eigener Richtung).
func launch_volley(flights: Array[FireballFlight]) -> void:
	for flight in flights:
		var projectile := projectile_scene.instantiate() as FireballProjectile
		projectile.setup(flight, _sprite_frames, sprite_config, fireball_config.hit_radius)
		projectile.set_debug_visible(_is_debug_visible)
		add_child(projectile)
		_projectiles.append(projectile)


## Ein Frame (das gedeckelte Delta): jeder Feuerball fliegt, trifft oder verlässt die Welt. Gibt
## alle Treffer dieses Frames zurück, in der Reihenfolge der Feuerbälle.
func advance(
	delta_ms: float, enemies: Array[TargetCandidate], world_size: Vector2
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		var flight := projectile.flight
		flight.advance(delta_ms / 1000.0)
		var strike := flight.strike_crowd(enemies, fireball_config.hit_radius)
		if strike != null:
			hits.append_array(strike.hits)
			if strike.ends_flight:
				_end_flight(projectile, flight.position)
				continue
		var status := flight.get_status(
			null, fireball_config.hit_radius, world_size, fireball_config.arena_exit_margin
		)
		if status == FireballFlight.Status.LEFT_ARENA:
			# Bahnende: Einschlag am Kartenrand statt außerhalb des sichtbaren Bereichs (PRD 6.2).
			_end_flight(projectile, flight.get_impact_position(world_size))
			continue
		projectile.sync_to_flight()
		still_flying.append(projectile)
	_projectiles = still_flying
	return hits


## Die Feuerbälle in der Luft, in der Reihenfolge des Abschusses.
func get_projectiles() -> Array[FireballProjectile]:
	return _projectiles.duplicate()


## Die Einschläge, die gerade spielen, der älteste zuerst.
func get_impacts() -> Array[FireballImpact]:
	return _impacts.duplicate()


## Zeigt den Trefferkreis jedes Feuerballs (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	for projectile in _projectiles:
		projectile.set_debug_visible(should_show)


func is_debug_visible() -> bool:
	return _is_debug_visible


func _end_flight(projectile: FireballProjectile, impact_position: Vector2) -> void:
	_spawn_impact(impact_position)
	remove_child(projectile)
	projectile.queue_free()


## Spielt den Einschlag einmalig an; über `impact_max_concurrent` hinaus geht der älteste.
func _spawn_impact(impact_position: Vector2) -> void:
	while _impacts.size() >= sprite_config.impact_max_concurrent:
		var oldest: FireballImpact = _impacts.pop_front()
		oldest.queue_free()

	var impact := impact_scene.instantiate() as FireballImpact
	impact.setup(_sprite_frames, sprite_config)
	impact.position = impact_position
	impact.finished.connect(_on_impact_finished)
	add_child(impact)
	_impacts.append(impact)


func _on_impact_finished(impact: FireballImpact) -> void:
	_impacts.erase(impact)
