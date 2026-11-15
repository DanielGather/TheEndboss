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

## Ein Feuerball hat ein Ziel getroffen: wo (Arena-Einheiten), mit welchem Wurf und welches Ziel
## (`CombatTarget.target_id`).
signal hit_registered(hit_position: Vector2, damage_roll: DamageRoll, target_id: int)
## Ein Feuerball eines Kunstwerk-Effekts hat getroffen (der zweite des Zwillingsfeuers oder die
## Explosion eines Glutkerns): wo, mit welchem Wurf, mit welchem Anteil des Lebensraubs und welches
## Ziel. Der Aufrufer behandelt ihn wie einen Treffer, nur ohne Fehlschuss-Folgen.
signal effect_hit_registered(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
)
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

## Die Kunstwerk-Effekte des Feuerballs. `_ready` füllt sie aus dem aktiven Raster (sie gelten für
## den ganzen Kampf); ein Test setzt eigene.
var effects: FireballEffects = FireballEffects.new()

## Die Features der Schlüsselknoten des Passivbaums (mehr Feuerbälle, Durchschlag, Explosion,
## Tempo, Abklingzeit, Schaden). `_ready` füllt sie aus dem Spielstand; ein Test setzt eigene.
var boost: BossFireballBoost = BossFireballBoost.new()
## Blinkfeuer: die kritischen Schüsse nach einem Blink (die Arena meldet den Blink mit `on_blink`).
var blink_crits: BlinkCritShots = BlinkCritShots.create(0)

var _attack: FireballAttack = null
var _pending_twins: Array[PendingTwin] = []
var _sprite_frames: SpriteFrames = null
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false


func _ready() -> void:
	rng.randomize()
	effects = FireballEffects.create(GameState.get_active_artwork_effects())
	boost = BossFireballBoost.from_effects(GameState.get_passive_fireball_effects())
	blink_crits = BlinkCritShots.create(boost.crit_shots_after_blink)
	_attack = FireballAttack.create(fireball_config)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)


## Darf jetzt geworfen werden?
func can_throw() -> bool:
	return _attack.can_throw()


## Startet die Abklingzeit (Basis aus der Config, `cooldown_reduction` aus den Endwerten): beim
## Schussbefehl, nicht erst beim Erzeugen des Feuerballs. Ein Schlüsselknoten verkürzt sie weiter.
func start_cooldown(cooldown_reduction: float) -> void:
	_attack.start_cooldown(cooldown_reduction, boost.cooldown_multiplier)


## Die Abklingzeit des Feuerballs (die Anzeige liest Restzeit und Fortschritt).
func get_cooldown() -> AbilityCooldown:
	return _attack.cooldown


## Der zweite Feuerball des Zwillingsfeuers, der auf seinen Start wartet.
class PendingTwin:
	var remaining_ms: float
	var flight: FireballFlight


## Erzeugt einen Feuerball an `origin` (Stabspitze) mit fester Flugrichtung `direction_rad`
## (Bogenmaß, `Aim.launch_angle_rad`). Der Schaden wird jetzt aus den Charakterwerten gewürfelt. Ist
## der Schuss ein Glutkern, ist der Feuerball größer und explodiert; ein Zwillings-Schuss schickt
## nach der Verzögerung einen zweiten Feuerball mit eigenem Wurf hinterher. Die Schlüsselknoten des
## Passivbaums (`boost`) gelten für jeden Feuerball; ihre zusätzlichen Feuerbälle fliegen im Fächer
## mit eigenem Wurf und ihrem Anteil am Schaden (ohne Zwillingsfeuer und Glutkern).
func launch(origin: Vector2, direction_rad: float, stats: FireballCombatStats) -> void:
	AudioService.play(SoundEvent.Id.FIREBALL_CAST)
	var boosted := boost.apply_to_stats(stats, blink_crits.take_shot())
	var flight := _launch_boosted(origin, direction_rad, boosted)
	var plan: FireballShotPlan = effects.plan_next_shot() if effects.has_any() else null
	if plan != null and plan.is_ember_core:
		effects.mark_ember_core(flight)
	_add_projectile(flight)
	_launch_extra_projectiles(origin, direction_rad, boosted)
	if plan == null or not plan.fires_twin:
		return

	var twin := PendingTwin.new()
	twin.remaining_ms = effects.get_twin_delay_ms()
	twin.flight = _launch_boosted(
		origin, direction_rad + effects.get_twin_angle_offset_rad(), boosted
	)
	effects.mark_twin(twin.flight)
	_pending_twins.append(twin)


## Ein Feuerball des Spiegelbilds (PRD Schmiede-Kunstwerke 3, Runde 3): fliegt und trifft wie jeder
## andere, zählt aber nicht als eigener Schuss (kein Zwillingsfeuer, kein Glutkern, kein Ton).
func launch_echo(origin: Vector2, direction_rad: float, stats: FireballCombatStats) -> void:
	_add_projectile(_launch_boosted(origin, direction_rad, boost.apply_to_stats(stats)))


## Ein Frame: lässt die Abklingzeit laufen, bewegt jeden Feuerball und meldet Treffer und
## Fehlschüsse. `delta_ms` ist schon auf `max_frame_delta_ms` gedeckelt, `targets` sind die Ziele,
## die die Feuerbälle treffen können (leer: nichts zu treffen); ein Feuerball trifft das erste auf
## seinem Weg (`FireballFlight.find_first_target`).
func advance(delta_ms: float, arena_size: Vector2, targets: Array[CombatTarget]) -> void:
	_attack.tick(delta_ms)
	_release_due_twins(delta_ms)

	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		var flight := projectile.flight
		flight.advance(delta_ms / 1000.0)
		var struck := flight.find_first_target(targets, fireball_config.hit_radius)
		if struck != null:
			if _resolve_hit(projectile, struck, targets):
				projectile.sync_to_flight()
				still_flying.append(projectile)
			continue
		var status := flight.get_status(
			null, fireball_config.hit_radius, arena_size, fireball_config.arena_exit_margin
		)
		if status == FireballFlight.Status.FLYING:
			projectile.sync_to_flight()
			still_flying.append(projectile)
			continue
		_resolve_miss(projectile, arena_size)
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


## Ein Feuerball hat ein Ziel getroffen: Einschlag zeigen, melden und abräumen, außer er schlägt
## durch (Schlüsselknoten, nie durch die Wand des Käfigs): Dann fliegt er weiter und trifft dieses
## Ziel nicht noch einmal. Gibt zurück, ob er weiterfliegt.
func _resolve_hit(
	projectile: FireballProjectile, struck: CombatTarget, targets: Array[CombatTarget]
) -> bool:
	var flight := projectile.flight
	_spawn_impact(flight.position)
	var pierces := flight.pierce_hits_remaining > 0 and struck.kind != CombatTarget.Kind.CAGE
	if pierces:
		flight.pierce_hits_remaining -= 1
		flight.register_strike(struck.target_id)
	else:
		projectile.queue_free()
	_report_hit(flight, struck, targets)
	return pierces


## Meldet einen Treffer. Der zweite Feuerball des Zwillingsfeuers meldet sich als Effekt-Treffer;
## ein Treffer mit Explosion (Glutkern, Schlüsselknoten) meldet zusätzlich die Explosion an jedem
## Ziel, dessen Kreis im Radius liegt (auch am getroffenen).
func _report_hit(
	flight: FireballFlight, struck: CombatTarget, targets: Array[CombatTarget]
) -> void:
	if flight.is_twin:
		effect_hit_registered.emit(
			flight.position, flight.damage_roll, flight.lifesteal_coefficient, struck.target_id
		)
		return

	hit_registered.emit(flight.position, flight.damage_roll, struck.target_id)
	if flight.explosion_radius <= 0.0:
		return
	var explosion_roll := DamageRoll.create(
		flight.damage_roll.damage * flight.explosion_damage_multiplier, false
	)
	for target in targets:
		var reach := flight.explosion_radius + target.hitbox.radius
		if flight.position.distance_to(target.hitbox.center) <= reach:
			effect_hit_registered.emit(
				flight.position,
				explosion_roll,
				flight.explosion_lifesteal_coefficient,
				target.target_id
			)


## Ein Feuerball hat die Arena verlassen, ohne zu treffen: Einschlag am Rand, melden, abräumen. Der
## zweite Feuerball des Zwillingsfeuers ist nie ein Fehlschuss.
func _resolve_miss(projectile: FireballProjectile, arena_size: Vector2) -> void:
	var flight := projectile.flight
	var impact_position := flight.get_impact_position(arena_size)
	_spawn_impact(impact_position)
	if not flight.is_twin:
		fireball_missed.emit(impact_position)
	projectile.queue_free()


## Lässt die wartenden Zwillinge laufen; wer an der Reihe ist, fliegt jetzt los.
func _release_due_twins(delta_ms: float) -> void:
	var still_waiting: Array[PendingTwin] = []
	for twin in _pending_twins:
		twin.remaining_ms -= delta_ms
		if twin.remaining_ms <= 0.0:
			_add_projectile(twin.flight)
		else:
			still_waiting.append(twin)
	_pending_twins = still_waiting


## Ein Feuerball mit eigenem Wurf und den Features der Schlüsselknoten (Tempo, Durchschlag,
## Explosion); `stats` tragen den Schadensfaktor schon.
func _launch_boosted(
	origin: Vector2, direction_rad: float, stats: FireballCombatStats
) -> FireballFlight:
	var flight := _attack.launch(origin, direction_rad, stats, rng)
	boost.apply_to_flight(flight)
	return flight


## Die zusätzlichen Feuerbälle der Schlüsselknoten: je einer im Fächer um die Flugrichtung, mit
## seinem Anteil am Schaden.
func _launch_extra_projectiles(
	origin: Vector2, direction_rad: float, stats: FireballCombatStats
) -> void:
	for plan: AbilityProjectilePlan in boost.projectile_plans.slice(1):
		var share := FireballCombatStats.create(
			stats.damage * plan.damage_multiplier,
			stats.crit_chance,
			stats.crit_damage,
			stats.cooldown_reduction
		)
		var angle := direction_rad + deg_to_rad(plan.angle_offset_deg)
		_add_projectile(_launch_boosted(origin, angle, share))


func _add_projectile(flight: FireballFlight) -> void:
	var projectile := projectile_scene.instantiate() as FireballProjectile
	projectile.setup(flight, _sprite_frames, sprite_config, fireball_config.hit_radius)
	projectile.set_debug_visible(_is_debug_visible)
	add_child(projectile)
	_projectiles.append(projectile)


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
