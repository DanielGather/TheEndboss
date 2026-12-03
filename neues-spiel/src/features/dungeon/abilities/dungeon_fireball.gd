class_name DungeonFireball
extends Node2D
## Die Feuerbälle der Spielfigur im Dungeon als Szene (`AbilityController.ts` in TheIdle, ohne die
## Zielwahl): Sie führt aus, was die Domain entscheidet (`DungeonFireballShots`: Flug, Treffer in
## der Menge, Durchschlag, Explosion, Zwillinge, Bumerang, Splitter, Pfützen), und zeigt es: ein
## Geschoss je Feuerball, ein Einschlag am letzten Treffer und am Rand der Welt, die Pfützen.
## Wiederverwendet aus dem Boss-Kampf (7b): Flug und Wurf (`FireballFlight`, `FireballDamage`),
## Aussehen (`FireballProjectile`, `FireballImpact`, `FireballSpriteConfig`), Trefferradius und Rand
## (`FireballConfig`); kein zweiter Feuerball.
##
## Wann und wohin geschossen wird, entscheidet `FireballAutoCast`, die Salve baut `FireballVolley`;
## die Welt übergibt sie hier (`launch_shot`, `launch_volley`). `advance` gibt die Treffer zurück,
## was sie anrichten (Schaden, Lebensraub, Schadenszahl), entscheidet die Welt (Call down, signal
## up per Rückgabe).

## Trefferradius und Rand der Welt.
@export var fireball_config: FireballConfig:
	set(value):
		fireball_config = value
		_shots.config = value
## Flug- und Einschlag-Clips, Größe und Drehpunkt.
@export var sprite_config: FireballSpriteConfig
## Die Szene eines Geschosses (`FireballProjectile`).
@export var projectile_scene: PackedScene
## Die Szene eines Einschlags (`FireballImpact`).
@export var impact_scene: PackedScene
## Das Zeichen der Ruhigen Hand über der Lebensleiste.
@export var steady_hand_view_config: SteadyHandViewConfig

## Die Kunstwerk-Effekte des Feuerballs (Zwillingsfeuer, Glutkern). `_ready` füllt sie aus dem
## aktiven Raster; sie gelten für den ganzen Lauf. Ein Test setzt eigene.
var effects: FireballEffects:
	get:
		return _shots.effects
	set(value):
		_shots.effects = value
## Blinkfeuer (Schlüsselknoten): die kritischen Schüsse nach einem Blink. `_ready` liest die Zahl
## aus dem Passivbaum; die Welt meldet den Blink (`on_blink`).
var blink_crits: BlinkCritShots:
	get:
		return _shots.blink_crits
	set(value):
		_shots.blink_crits = value
## Der Spielbereich des Laufs, wenn er mitläuft (unendliche Karte): Dort enden die Feuerbälle an
## seinem Rand. Leer = Welt ab (0, 0).
var play_area: PlayArea = null

var _shots: DungeonFireballShots = DungeonFireballShots.new()
var _sprite_frames: SpriteFrames = null
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false
var _puddles_view: EmberPuddlesView = null
## Das Talent Ruhige Hand, wenn gewählt; sonst `null`. Gilt für den ganzen Lauf.
var _steady_hand: SteadyHandEffect = null
var _steady_hand_view: SteadyHandView = null
## Das Aussehen je Element (Wechsel-Rune: getönte Kopie der Config, PRD Elemente und Zustände 7).
var _sprite_configs: Dictionary[Element.Kind, FireballSpriteConfig] = {}
## Das Element des zuletzt abgeschossenen Feuerballs: Die Einschläge bekommen sein Aussehen (in
## einem Lauf haben alle Feuerbälle dasselbe Element).
var _last_element: Element.Kind = Element.Kind.FIRE


func _ready() -> void:
	effects = FireballEffects.create(GameState.get_active_artwork_effects())
	var passive_tally := AbilityEffectTally.from_effects(GameState.get_passive_effects())
	blink_crits = BlinkCritShots.create(passive_tally.crit_shots_after_blink)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)
	_puddles_view = EmberPuddlesView.new()
	add_child(_puddles_view)
	var mastery_effects := GameState.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
	_steady_hand = AbilityEffectTally.from_effects(mastery_effects).fireball_talents.steady_hand
	_steady_hand_view = SteadyHandView.new()
	_steady_hand_view.setup(steady_hand_view_config)
	add_child(_steady_hand_view)


## Ein Schuss der Figur (`DungeonFireballShots.launch_shot`): Ton, Salve samt Kunstwerk-Effekten.
func launch_shot(
	stats: EffectiveAbilityStats, base_angle_rad: float, muzzle: Vector2, rng: RandomNumberGenerator
) -> void:
	AudioService.play(SoundEvent.Id.FIREBALL_CAST)
	_add_projectiles(_shots.launch_shot(stats, base_angle_rad, muzzle, rng))


## Die Werte des nächsten Schusses mit Letzter Glut und Feuertanz (`DungeonFireballShots.adapt`).
func adapt(stats: EffectiveAbilityStats, hp_fraction: float) -> EffectiveAbilityStats:
	return _shots.adapt(stats, hp_fraction)


## Die Schuss-Relikte des Laufs (Zwillingsdocht, Spiegelscherbe; PRD_Relikte_Katalog 3).
func apply_relics(modifiers: RunModifiers, config: RelicRunConfig) -> void:
	_shots.twin_wick_every_nth = modifiers.twin_wick_every_nth
	_shots.twin_wick_delay_ms = config.twin_wick_delay_ms
	_shots.twin_wick_angle_offset_rad = deg_to_rad(config.twin_wick_angle_offset_deg)
	_shots.mirror_shot_damage = modifiers.mirror_shot_damage


## Zeigt die Feuerbälle eines Schusses (alle an der Stabspitze, je mit eigener Richtung).
func launch_volley(flights: Array[FireballFlight]) -> void:
	_shots.launch_volley(flights)
	_add_projectiles(flights)


## Ein Frame (das gedeckelte Delta): jeder Feuerball fliegt, trifft oder verlässt die Welt; einer
## auf dem Rückweg folgt der Figur (`player_position`). Gibt alle Treffer dieses Frames zurück
## (`DungeonFireballShots.advance`).
func advance(
	delta_ms: float,
	enemies: Array[TargetCandidate],
	world_size: Vector2,
	player_position: Vector2 = Vector2.ZERO
) -> Array[AbilityHit]:
	var origin := play_area.get_origin() if play_area != null else Vector2.ZERO
	var step := _shots.advance(delta_ms, enemies, world_size, player_position, origin)
	_add_projectiles(step.launched_flights)
	_sync_projectiles()
	for impact_position in step.impact_positions:
		_spawn_impact(impact_position)
	_puddles_view.show_puddles(_shots.get_puddles())
	_steady_hand_view.position = player_position
	_steady_hand_view.visible = _shots.is_steady(_steady_hand)
	return step.hits


## Die Figur ist tot: Das Zeichen der Ruhigen Hand bleibt für den Rest des Laufs weg.
func end_steady_hand() -> void:
	_steady_hand = null
	_steady_hand_view.visible = false


## Zeigt die Figur gerade das Zeichen der Ruhigen Hand?
func is_steady_hand_shown() -> bool:
	return _steady_hand_view.visible


## Die Feuerpfützen, die gerade brennen.
func get_puddles() -> Array[EmberPuddle]:
	return _shots.get_puddles()


## Die Feuerbälle in der Luft, in der Reihenfolge des Abschusses.
func get_projectiles() -> Array[FireballProjectile]:
	return _projectiles.duplicate()


## Die Einschläge, die gerade spielen, der älteste zuerst.
func get_impacts() -> Array[FireballImpact]:
	return _impacts.duplicate()


## Das Aussehen eines Feuerballs dieses Elements: Die Config zeigt Feuer; Frost und Blitz bekommen
## vorerst eine Kopie in der Akzentfarbe ihres Elements (`ElementConfig`), bis Etappe 7a eigene
## Geschosse bringt.
func get_sprite_config_for(element: Element.Kind) -> FireballSpriteConfig:
	if _sprite_configs.has(element):
		return _sprite_configs[element]
	var element_config := (
		GameState.game_content.element_config if GameState.game_content != null else null
	)
	var element_def := element_config.get_element(element) if element_config != null else null
	if element == Element.Kind.FIRE or element_def == null or sprite_config.effect_look == null:
		return sprite_config
	var tinted := sprite_config.duplicate() as FireballSpriteConfig
	tinted.effect_look = sprite_config.effect_look.tinted(element_def.accent_color)
	_sprite_configs[element] = tinted
	return tinted


## Zeigt den Trefferkreis jedes Feuerballs (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	for projectile in _projectiles:
		projectile.set_debug_visible(should_show)


func is_debug_visible() -> bool:
	return _is_debug_visible


func _add_projectiles(flights: Array[FireballFlight]) -> void:
	for flight in flights:
		var projectile := projectile_scene.instantiate() as FireballProjectile
		_last_element = flight.element
		projectile.setup(
			flight,
			_sprite_frames,
			get_sprite_config_for(flight.element),
			_shots.get_hit_radius(flight)
		)
		projectile.set_debug_visible(_is_debug_visible)
		add_child(projectile)
		_projectiles.append(projectile)


## Bewegt die Geschosse mit ihren Feuerbällen und räumt die ab, deren Feuerball nicht mehr fliegt.
func _sync_projectiles() -> void:
	var flying := _shots.get_flights()
	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		if flying.has(projectile.flight):
			projectile.sync_to_flight()
			still_flying.append(projectile)
		else:
			projectile.queue_free()
	_projectiles = still_flying


## Spielt den Einschlag einmalig an; über `impact_max_concurrent` hinaus geht der älteste.
func _spawn_impact(impact_position: Vector2) -> void:
	while _impacts.size() >= sprite_config.impact_max_concurrent:
		var oldest: FireballImpact = _impacts.pop_front()
		oldest.queue_free()

	var impact := impact_scene.instantiate() as FireballImpact
	impact.setup(_sprite_frames, get_sprite_config_for(_last_element))
	impact.position = impact_position
	impact.finished.connect(_on_impact_finished)
	add_child(impact)
	_impacts.append(impact)


func _on_impact_finished(impact: FireballImpact) -> void:
	_impacts.erase(impact)
