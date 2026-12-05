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
## Wann und wohin geschossen wird, entscheidet der Start-Zauber (`FireballStartSpell`), die Salve
## baut `FireballVolley`; der `DungeonSpellcaster` übergibt sie hier (`launch_shot`,
## `launch_volley`). `advance` gibt die Treffer zurück,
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
## Stumm (Vorschau der Formen im Talente-Screen): kein Ton beim Wurf.
var is_muted: bool = false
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
## Das Aussehen je Element (Wechsel-Rune: Geschoss und Einschlag des Elements, PRD Elemente und
## Zustände 6.5).
var _looks: ElementFireballLooks = null
## Die steckenden Geschosse der Rune Zeitzünder.
var _charge_marks: DelayedChargeMarks = null
## Wände, Ringe, Kristalle, Kältewellen und Reifspuren der Frostlanze; `null` bis die Geschosse
## einer Frostlanze gehören.
var _lance_view: FrostLanceGroundView = null


func _ready() -> void:
	effects = FireballEffects.create(GameState.get_active_artwork_effects())
	var passive_tally := AbilityEffectTally.from_effects(GameState.get_passive_effects())
	blink_crits = BlinkCritShots.create(passive_tally.crit_shots_after_blink)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)
	_puddles_view = EmberPuddlesView.new()
	add_child(_puddles_view)
	# Die Ruhige Hand gilt nur, wenn der Feuerball der Start-Zauber ist; sonst stünde ihr Zeichen über
	# der Figur, ohne dass sie wirkt (PRD Kettenblitz/Pulsschlag, Etappe 5).
	if GameState.get_start_ability_id() == DungeonAbility.Id.FIREBALL:
		var mastery_effects := GameState.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
		_steady_hand = AbilityEffectTally.from_effects(mastery_effects).fireball_talents.steady_hand
	_steady_hand_view = SteadyHandView.new()
	_steady_hand_view.setup(steady_hand_view_config)
	add_child(_steady_hand_view)
	_charge_marks = DelayedChargeMarks.create(sprite_config.course_look)
	# Die Ladung steckt im Gegner: über allen Gegnern zeichnen (deren Tiefe folgt der Höhe).
	_charge_marks.z_as_relative = false
	_charge_marks.z_index = EnemyView.MAX_Z_INDEX
	add_child(_charge_marks)


## Ein Schuss der Figur (`DungeonFireballShots.launch_shot`): Ton, Salve samt Kunstwerk-Effekten.
## `aim_distance_px`: so weit ist das Ziel (dort laufen die Bögen eines Eisspeer-Fächers zusammen;
## 0 = unbekannt).
func launch_shot(
	stats: EffectiveAbilityStats,
	base_angle_rad: float,
	muzzle: Vector2,
	rng: RandomNumberGenerator,
	aim_distance_px: float = 0.0
) -> void:
	var is_lance := _shots.frost_lance != null
	if not is_muted:
		AudioService.play(
			SoundEvent.Id.FROST_LANCE_CAST if is_lance else SoundEvent.Id.FIREBALL_CAST
		)
	var flights := _shots.launch_shot(stats, base_angle_rad, muzzle, rng)
	for flight in flights:
		if flight.lance != null and flight.lance.fan != null:
			flight.lance.fan.reach_px = aim_distance_px
	_add_projectiles(flights)


## Die Feuerbälle ohne Szene; der Start-Zauber (`FireballStartSpell`) umschließt sie.
func get_shots() -> DungeonFireballShots:
	return _shots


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
	for impact_index in step.impact_positions.size():
		_spawn_impact(step.impact_positions[impact_index], step.impact_elements[impact_index])
	_puddles_view.show_puddles(_shots.get_puddles())
	_charge_marks.show_charges(_shots.get_charges())
	_show_lance_ground(delta_ms)
	_steady_hand_view.position = player_position
	_steady_hand_view.visible = _shots.is_steady(_steady_hand)
	return step.hits


## Die Optik der Frostlanzen-Formen am Boden; `null`, solange keine Frostlanze geworfen hat.
func get_lance_view() -> FrostLanceGroundView:
	return _lance_view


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
## ihr eigenes Geschoss aus der `ElementConfig` (`ElementFireballLooks`).
func get_sprite_config_for(element: Element.Kind) -> FireballSpriteConfig:
	return _get_looks().sprite_config_for(element)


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
		projectile.setup(
			flight,
			_sprite_frames,
			get_sprite_config_for(flight.element),
			_shots.get_hit_radius(flight),
			_get_looks().look_for(flight.element),
			_get_looks().is_simple_at(_projectiles.size())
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


## Spielt den Einschlag im Aussehen seines Elements einmalig an; über `impact_max_concurrent` hinaus
## geht der älteste.
func _spawn_impact(impact_position: Vector2, element: Element.Kind) -> void:
	while _impacts.size() >= sprite_config.impact_max_concurrent:
		var oldest: FireballImpact = _impacts.pop_front()
		oldest.queue_free()

	var impact := impact_scene.instantiate() as FireballImpact
	var looks := _get_looks()
	impact.setup(
		_sprite_frames,
		looks.sprite_config_for(element),
		looks.look_for(element),
		looks.get_flash_factor_now()
	)
	impact.position = impact_position
	impact.finished.connect(_on_impact_finished)
	add_child(impact)
	_impacts.append(impact)


func _on_impact_finished(impact: FireballImpact) -> void:
	_impacts.erase(impact)


## Wände, Ringe, Kristalle, Kältewellen und Reifspuren der Frostlanze (erst, wenn die Geschosse
## einer Frostlanze mit Look gehören).
func _show_lance_ground(delta_ms: float) -> void:
	if _lance_view == null:
		if _shots.frost_lance == null or _shots.frost_lance.look == null:
			return
		_lance_view = FrostLanceGroundView.create(_shots.frost_lance.look)
		_lance_view.z_as_relative = false
		_lance_view.z_index = _shots.frost_lance.look.dungeon_ground_z_index
		add_child(_lance_view)
		move_child(_lance_view, _puddles_view.get_index() + 1)
	_lance_view.show_ground(_shots.lance_ground, _shots.get_flights(), delta_ms)


## Das Aussehen je Element, neu, wenn ein Test die Config getauscht hat.
func _get_looks() -> ElementFireballLooks:
	if _looks == null or _looks.get_sprite_config() != sprite_config:
		_looks = ElementFireballLooks.from_game_state(sprite_config)
	return _looks
