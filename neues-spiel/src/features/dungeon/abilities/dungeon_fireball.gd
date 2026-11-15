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
##
## Mit dem Talent Bumerang erlischt ein Feuerball nicht am Ende seiner Bahn (letzter Treffer,
## größte Reichweite oder Rand der Welt), sondern kehrt um und fliegt der Figur nach; bei ihr
## erlischt er ohne Einschlag, ebenso nach dem ersten Treffer auf dem Rückweg (ohne Durchschlag).
## Mit Splitterglut zerfällt er an seinem ersten Treffer in Splitter (`FireballShatter`, eigene
## Geschosse, die an ihrer Reichweite ohne Einschlag erlöschen); mit Glutsamen hinterlässt jeder
## direkte Treffer eine Feuerpfütze (`EmberPuddleField`, gezeigt von `EmberPuddlesView`), deren
## Takte mit den Treffern zurückkommen. Sonnenfeuer vergrößert den Trefferkreis
## (`FireballFlight.hit_radius_scale`); mit der Meisterkarte Korona legt der Feuerball entlang
## seiner Bahn einen Schweif aus Pfützen.

## Trefferradius und Rand der Welt.
@export var fireball_config: FireballConfig
## Flug- und Einschlag-Clips, Größe und Drehpunkt.
@export var sprite_config: FireballSpriteConfig
## Die Szene eines Geschosses (`FireballProjectile`).
@export var projectile_scene: PackedScene
## Die Szene eines Einschlags (`FireballImpact`).
@export var impact_scene: PackedScene

## Die Kunstwerk-Effekte des Feuerballs (Zwillingsfeuer, Glutkern). `_ready` füllt sie aus dem
## aktiven Raster; sie gelten für den ganzen Lauf. Ein Test setzt eigene.
var effects: FireballEffects = FireballEffects.new()
## Blinkfeuer (Schlüsselknoten): die kritischen Schüsse nach einem Blink. `_ready` liest die Zahl
## aus dem Passivbaum; die Welt meldet den Blink (`on_blink`).
var blink_crits: BlinkCritShots = BlinkCritShots.create(0)

var _sprite_frames: SpriteFrames = null
var _pending_twins: Array[PendingTwin] = []
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false
var _puddles: EmberPuddleField = EmberPuddleField.new()
var _puddles_view: EmberPuddlesView = null
## Splitter, die in diesem Frame entstanden sind; sie starten nach der Schleife.
var _new_shards: Array[FireballFlight] = []


func _ready() -> void:
	effects = FireballEffects.create(GameState.get_active_artwork_effects())
	var passive_tally := AbilityEffectTally.from_effects(GameState.get_passive_fireball_effects())
	blink_crits = BlinkCritShots.create(passive_tally.crit_shots_after_blink)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)
	_puddles_view = EmberPuddlesView.new()
	add_child(_puddles_view)


## Der zweite Feuerball des Zwillingsfeuers, der auf seinen Start wartet.
class PendingTwin:
	var remaining_ms: float
	var flights: Array[FireballFlight]


## Ein Schuss der Figur: die Salve, dazu was die Kunstwerk-Effekte daraus machen. Jeder Glutkern-
## Schuss macht seine Feuerbälle zu Glutkernen, jeder Zwillings-Schuss schickt dieselbe Salve noch
## einmal los (`delay`, leicht versetzt, eigener Wurf je Feuerball). Der Zähler gehört zum Lauf.
func launch_shot(
	stats: EffectiveAbilityStats, base_angle_rad: float, muzzle: Vector2, rng: RandomNumberGenerator
) -> void:
	AudioService.play(SoundEvent.Id.FIREBALL_CAST)
	var is_forced_crit := blink_crits.take_shot()
	var flights := FireballVolley.launch(stats, base_angle_rad, muzzle, rng, is_forced_crit)
	if not effects.has_any():
		launch_volley(flights)
		return

	var plan := effects.plan_next_shot()
	if plan.is_ember_core:
		for flight in flights:
			effects.mark_ember_core(flight)
	launch_volley(flights)
	if not plan.fires_twin:
		return

	var twin := PendingTwin.new()
	twin.remaining_ms = effects.get_twin_delay_ms()
	twin.flights = FireballVolley.launch(
		stats, base_angle_rad + effects.get_twin_angle_offset_rad(), muzzle, rng, is_forced_crit
	)
	for twin_flight in twin.flights:
		effects.mark_twin(twin_flight)
	_pending_twins.append(twin)


## Zeigt die Feuerbälle eines Schusses (alle an der Stabspitze, je mit eigener Richtung).
func launch_volley(flights: Array[FireballFlight]) -> void:
	for flight in flights:
		var projectile := projectile_scene.instantiate() as FireballProjectile
		projectile.setup(flight, _sprite_frames, sprite_config, _hit_radius_of(flight))
		projectile.set_debug_visible(_is_debug_visible)
		add_child(projectile)
		_projectiles.append(projectile)


## Ein Frame (das gedeckelte Delta): jeder Feuerball fliegt, trifft oder verlässt die Welt; einer
## auf dem Rückweg folgt der Figur (`player_position`). Gibt alle Treffer dieses Frames zurück, in
## der Reihenfolge der Feuerbälle, dem Feuerball zugeordnet (`AbilityHit.SOURCE_FIREBALL`: seine
## Kills zählen für seinen Talentbaum).
func advance(
	delta_ms: float,
	enemies: Array[TargetCandidate],
	world_size: Vector2,
	player_position: Vector2 = Vector2.ZERO
) -> Array[AbilityHit]:
	_release_due_twins(delta_ms)
	var hits: Array[AbilityHit] = []
	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		if _advance_projectile(projectile, delta_ms, enemies, world_size, player_position, hits):
			projectile.sync_to_flight()
			still_flying.append(projectile)
	_projectiles = still_flying
	if not _new_shards.is_empty():
		launch_volley(_new_shards)
		_new_shards = []
	hits.append_array(_puddles.advance(delta_ms, enemies))
	_show_puddles()
	return AbilityHit.attribute_all(hits, AbilityHit.SOURCE_FIREBALL)


## Die Feuerpfützen, die gerade brennen.
func get_puddles() -> Array[EmberPuddle]:
	return _puddles.get_puddles()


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


## Ein Feuerball in diesem Frame; seine Treffer kommen in `hits`. Gibt zurück, ob er weiterfliegt.
func _advance_projectile(
	projectile: FireballProjectile,
	delta_ms: float,
	enemies: Array[TargetCandidate],
	world_size: Vector2,
	player_position: Vector2,
	hits: Array[AbilityHit]
) -> bool:
	var flight := projectile.flight
	if flight.is_returning:
		flight.steer_toward(player_position)
	flight.advance(delta_ms / 1000.0)
	_drop_trail(flight)
	var is_caught := (
		flight.is_returning
		and flight.position.distance_to(player_position) <= flight.talents.boomerang_catch_radius_px
	)
	if is_caught or (flight.is_shard() and flight.has_reached_range()):
		projectile.queue_free()
		return false
	var strike := flight.strike_crowd(enemies, _hit_radius_of(flight))
	if strike != null:
		hits.append_array(strike.hits)
		_seed_puddle(flight, strike.hits[0].amount)
		if flight.get_shatter_count() > 0:
			_new_shards.append_array(FireballShatter.split(flight, strike.hits[0].amount))
			_end_flight(projectile, flight.position)
			return false
		if strike.ends_flight:
			return _turn_back_or_end(projectile, flight.position)
	if flight.can_turn_back() and flight.has_reached_range():
		flight.turn_back()
	var status := flight.get_status(
		null, fireball_config.hit_radius, world_size, fireball_config.arena_exit_margin
	)
	if status == FireballFlight.Status.LEFT_ARENA and not flight.is_returning:
		# Bahnende: Einschlag am Kartenrand statt außerhalb des sichtbaren Bereichs (PRD 6.2).
		return _turn_back_or_end(projectile, flight.get_impact_position(world_size))
	return true


## Das Ende der Bahn: Einschlag an `impact_position`; mit Bumerang kehrt er danach um und fliegt
## weiter, sonst erlischt er. Gibt zurück, ob er weiterfliegt.
func _turn_back_or_end(projectile: FireballProjectile, impact_position: Vector2) -> bool:
	if not projectile.flight.can_turn_back():
		_end_flight(projectile, impact_position)
		return false
	_spawn_impact(impact_position)
	projectile.flight.turn_back()
	return true


## Glutsamen: Ein direkter Treffer des Feuerballs (nicht eines Splitters) hinterlässt eine
## Feuerpfütze mit einem Anteil von `hit_damage`.
func _seed_puddle(flight: FireballFlight, hit_damage: float) -> void:
	if flight.talents == null or flight.talents.ember_seed == null or flight.is_shard():
		return
	_puddles.spawn(flight.position, hit_damage, flight.talents.ember_seed, flight.talents)


## Korona: Je `korona_drop_interval_px` Flugstrecke legt der Feuerball (nicht ein Splitter) eine
## Pfütze seines Schweifs mit einem Anteil seines Schadens.
func _drop_trail(flight: FireballFlight) -> void:
	if flight.talents == null or flight.talents.korona_trail == null or flight.is_shard():
		return
	while flight.traveled_px >= flight.next_trail_drop_px:
		_puddles.spawn(flight.position, flight.damage_roll.damage, flight.talents.korona_trail)
		flight.next_trail_drop_px += flight.talents.korona_drop_interval_px


func _show_puddles() -> void:
	_puddles_view.show_puddles(_puddles.get_puddles())


## Der Trefferkreis dieses Feuerballs (Sonnenfeuer vergrößert ihn).
func _hit_radius_of(flight: FireballFlight) -> float:
	return fireball_config.hit_radius * flight.hit_radius_scale


## Lässt die wartenden Zwillinge laufen; wer an der Reihe ist, startet jetzt.
func _release_due_twins(delta_ms: float) -> void:
	var still_waiting: Array[PendingTwin] = []
	for twin in _pending_twins:
		twin.remaining_ms -= delta_ms
		if twin.remaining_ms <= 0.0:
			launch_volley(twin.flights)
		else:
			still_waiting.append(twin)
	_pending_twins = still_waiting


func _end_flight(projectile: FireballProjectile, impact_position: Vector2) -> void:
	_spawn_impact(impact_position)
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
