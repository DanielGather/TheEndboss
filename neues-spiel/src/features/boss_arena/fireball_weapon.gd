class_name FireballWeapon
extends Node2D
## Der Feuerball der Spielfigur als Szene (`FireballAttack` und `WizardFireballVisuals` in
## fireball.behavior.ts und wizardFireball.visuals.ts in TheIdle): Sie führt aus, was die Domain
## entscheidet (`FireballAttack`: Abklingzeit und Abschuss, `FireballFlight`: Flug und Treffer), und
## zeigt es: ein Geschoss je Feuerball, ein Einschlag am Treffer und am Bahnende. Die Waffe sitzt im
## Ursprung der Arena, ihre Kinder haben Arena-Koordinaten.
##
## Sie meldet Treffer und Fehlschüsse per Signal; was ein Treffer anrichtet (Schaden am Ziel,
## Lebensraub, Schadenszahl), entscheidet der Aufrufer (die Arena, Regel 10: Call down, signal up).
## Der Aufrufer ruft `advance` einmal je Frame mit dem gedeckelten Delta (Beschluss 24), startet die
## Abklingzeit beim Schussbefehl (`start_cooldown`) und löst den Abschuss aus (`launch`), wenn die
## Cast-Animation den Feuerball freigibt.

## Ein Feuerball hat das Ziel getroffen: wo (Arena-Einheiten) und mit welchem Wurf.
signal hit_registered(hit_position: Vector2, damage_roll: DamageRoll)
## Ein Feuerball hat die Arena verlassen, ohne zu treffen: wo er am Rand einschlägt.
signal fireball_missed(impact_position: Vector2)

## Geschwindigkeit, Basis-Abklingzeit, Trefferradius und Rand der Arena.
@export var fireball_config: FireballConfig
## Flug- und Einschlag-Clips, Größe und Drehpunkt (Optik).
@export var sprite_config: FireballSpriteConfig
## Die Szene eines Geschosses (`FireballProjectile`).
@export var projectile_scene: PackedScene
## Die Szene eines Einschlags (`FireballImpact`).
@export var impact_scene: PackedScene

## Die Zufallsquelle für den Krit-Wurf (Regel 5: als Parameter, nicht `randf()`). In `_ready()` aus
## dem Zufall gesät; ein Test setzt einen mit festem Seed.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _attack: FireballAttack = null
var _sprite_frames: SpriteFrames = null
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false


func _ready() -> void:
	rng.randomize()
	_attack = FireballAttack.create(fireball_config)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)


## Darf jetzt geworfen werden?
func can_throw() -> bool:
	return _attack.can_throw()


## Startet die Abklingzeit (Basis aus der Config, `cooldown_reduction` aus den Endwerten): beim
## Schussbefehl, nicht erst beim Erzeugen des Feuerballs.
func start_cooldown(cooldown_reduction: float) -> void:
	_attack.start_cooldown(cooldown_reduction)


## Die Abklingzeit des Feuerballs (die Anzeige liest Restzeit und Fortschritt).
func get_cooldown() -> AbilityCooldown:
	return _attack.cooldown


## Erzeugt einen Feuerball an `origin` (Stabspitze) mit fester Flugrichtung `direction_rad`
## (Bogenmaß, `Aim.launch_angle_rad`). Der Schaden wird jetzt aus den Charakterwerten gewürfelt.
func launch(origin: Vector2, direction_rad: float, stats: FireballCombatStats) -> void:
	var flight := _attack.launch(origin, direction_rad, stats, rng)
	var projectile := projectile_scene.instantiate() as FireballProjectile
	projectile.setup(flight, _sprite_frames, sprite_config, fireball_config.hit_radius)
	projectile.set_debug_visible(_is_debug_visible)
	add_child(projectile)
	_projectiles.append(projectile)


## Ein Frame: lässt die Abklingzeit laufen, bewegt jeden Feuerball und meldet Treffer und
## Fehlschüsse. `delta_ms` ist schon auf `max_frame_delta_ms` gedeckelt, `target` der Kreis, den die
## Feuerbälle treffen können.
func advance(delta_ms: float, arena_size: Vector2, target: CircleHitbox) -> void:
	_attack.tick(delta_ms)

	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		projectile.flight.advance(delta_ms / 1000.0)
		var status := projectile.flight.get_status(
			target, fireball_config.hit_radius, arena_size, fireball_config.arena_exit_margin
		)
		if status == FireballFlight.Status.FLYING:
			projectile.sync_to_flight()
			still_flying.append(projectile)
			continue
		_resolve_ended_flight(projectile, status, arena_size)
	_projectiles = still_flying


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


## Ein Feuerball hat getroffen oder die Arena verlassen: Einschlag zeigen, melden, abräumen.
func _resolve_ended_flight(
	projectile: FireballProjectile, status: FireballFlight.Status, arena_size: Vector2
) -> void:
	var flight := projectile.flight
	if status == FireballFlight.Status.HIT:
		_spawn_impact(flight.position)
		hit_registered.emit(flight.position, flight.damage_roll)
	else:
		var impact_position := flight.get_impact_position(arena_size)
		_spawn_impact(impact_position)
		fireball_missed.emit(impact_position)
	projectile.queue_free()


## Spielt den Einschlag einmalig an. Über `impact_max_concurrent` hinaus wird der älteste entfernt.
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
