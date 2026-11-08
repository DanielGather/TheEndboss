class_name WarlockBoss
extends BossCharacter
## Der Warlock als Szene (`WarlockBoss` in warlock.behavior.ts in TheIdle, der Teil, der
## Pixi-Objekte anlegt, bewegt und aufräumt, und `WarlockBossSprite`/`warlock.visuals.ts`): Sie
## besitzt den Domain-Zustand (`WarlockBossState`: Leben, Phase, Bewegung, Fähigkeiten,
## Animationszustand), führt ihn jeden Frame weiter (`advance`) und hält ihre Ansichten nach: den
## Körper (`WarlockBody`), die Lebensleiste, für jedes Geschoss, jede Welle, jede Säule und jedes
## Ausklingen eine Ansicht und das Debug-Overlay. Die Wurzel sitzt im Ursprung der Arena, ihre
## Kinder haben Arena-Koordinaten.
##
## Die Szene führt nur aus: Alles, was entschieden wird (Takt, Ziele, Treffer, Zustand), entscheidet
## die Domain; sie meldet den Schaden an der Figur als Rückgabe von `advance` und den Tod als Signal
## (Regel 10: Call down, signal up). Die Ebenen von unten nach oben: Säulen (nach y sortiert),
## Körper, Wellen, Geschosse, Lebensleiste, Debug-Overlay. Ist der Boss besiegt, spielt der Körper
## den Tod, was in der Luft ist verschwindet, und der Boss bewegt sich, schießt und trifft nicht
## mehr (in der Referenz endet der Kampf beim Sieg sofort).

## Die Wut beginnt (einmal je Kampf). Die Arena lässt daraufhin die Kamera wackeln.
signal enraged(shake_px: float, shake_ms: float)
## Die Feuerwand erscheint: Die Arena lässt die Kamera kurz wackeln.
signal shake_requested(shake_px: float, shake_ms: float)

## Alle Spielzahlen: Leben, Phasen, Bewegung, Wut, Geschoss, Welle, Säulen.
@export var gameplay_config: WarlockGameplayConfig
## Optik: Körper, Clips, Hitboxen, Lebensleiste, Debug-Farben.
@export var visual_config: WarlockVisualConfig
## Die Szene des Körpers (`WarlockBody`).
@export var body_scene: PackedScene
## Die Szene einer Arkankugel (`ArcaneOrbView`).
@export var orb_view_scene: PackedScene
## Die Szene eines kurzen Effekts der Arkankugel (`ArcaneOrbEffect`): Einschlag und Blitz.
@export var orb_effect_scene: PackedScene
## Die Szene eines Geschosses (`WarlockBoltView`).
@export var bolt_view_scene: PackedScene
## Die Szene einer Welle (`WarlockWaveView`).
@export var wave_view_scene: PackedScene
## Die Szene einer Säule und ihres Ausklingens (`WarlockPillarView`).
@export var pillar_view_scene: PackedScene

var _state: WarlockBossState = null
var _body: WarlockBody = null
var _effect_frames: SpriteFrames = null
var _orb_art: ArcaneOrbArt = null
var _orb_views: Dictionary[int, ArcaneOrbView] = {}
var _orb_pool: Array[ArcaneOrbView] = []
var _bolt_views: Dictionary[int, Node2D] = {}
var _wave_views: Dictionary[int, Node2D] = {}
var _zone_views: Dictionary[int, Node2D] = {}
var _fade_out_views: Dictionary[int, Node2D] = {}
var _is_debug_visible: bool = false
var _has_announced_defeat: bool = false
var _has_announced_enrage: bool = false
var _last_player: CircleHitbox = null
var _last_arena_size: Vector2 = Vector2.ZERO

@onready var _pillars: Node2D = %Pillars
@onready var _waves: Node2D = %Waves
@onready var _bolts: Node2D = %Bolts
@onready var _orbs: Node2D = %Orbs
@onready var _sweep_wall_view: SweepWallView = %SweepWall
@onready var _beams_view: RotatingBeamsView = %RotatingBeams
@onready var _orb_effects: Node2D = %OrbEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: WarlockDebugOverlay = %DebugOverlay


func _ready() -> void:
	rng.randomize()
	# Eine `SpriteFrames` für alle Geschosse und Säulen: Die Clips ändern sich nie.
	_effect_frames = SpriteFramesBuilder.build(
		visual_config.get_effect_clips(), visual_config.frame_size
	)
	_orb_art = ArcaneOrbArt.build(gameplay_config.arcane_orb)
	# Der Körper bekommt die Config des Boss, bevor er bereit ist; er liegt über den Säulen.
	_body = body_scene.instantiate() as WarlockBody
	_body.config = visual_config
	add_child(_body)
	move_child(_body, _pillars.get_index() + 1)
	_health_bar.setup(visual_config.health_bar)
	_debug_overlay.setup(
		visual_config, gameplay_config.bolt.hit_radius, gameplay_config.arcane_orb.hitbox_radius_px
	)


## Beginnt den Kampf: Der Boss steht mit vollem Leben in Phase 1 auf dieser Position (Mitte des
## Körpers). Das Anlegen würfelt den ersten Abstand des Geschosses.
func begin(start_position: Vector2) -> void:
	_state = WarlockBossState.create(gameplay_config, visual_config, start_position, rng)
	_sync_body_and_bar()


func has_begun() -> bool:
	return _state != null


## Ein Frame des Boss. `delta_ms` ist das auf `max_frame_delta_ms` gedeckelte Delta, `player` die
## Hitbox der Figur, `arena_size` die Größe der Arena. Gibt den gesamten Schaden an der Figur in
## diesem Frame zurück; ihn wendet die Arena an. Ein Boss, der nicht begonnen hat oder besiegt ist,
## tut nichts.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	_last_player = player
	_last_arena_size = arena_size
	var damage_to_player := _state.advance(delta_ms, player, arena_size, rng)
	if _state.is_enraged() and not _has_announced_enrage:
		_announce_enrage()
	_sync_body_and_bar()
	_sync_sweep_wall_view(arena_size)
	_sync_rotating_beams_view(arena_size)
	_sync_orb_views()
	_sync_bolt_views()
	_sync_wave_views()
	_sync_pillar_views()
	if _is_debug_visible:
		_debug_overlay.show_shapes(_state, player, arena_size)
	return damage_to_player


## Schaden am Boss (der Feuerball der Spielfigur, Regel 9). Bei 0 Leben ist er besiegt: Der Körper
## spielt den Tod, was in der Luft ist verschwindet, und `defeated` wird gemeldet (einmal).
func take_damage(amount: float) -> void:
	if _state == null:
		return
	_state.take_damage(amount)
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())
	if _state.is_defeated() and not _has_announced_defeat:
		_announce_defeat()


## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen.
func heal_on_player_miss(miss_count: int) -> void:
	if _state == null:
		return
	_state.heal_on_player_miss(miss_count)
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())


## Der Kollisionskreis des Boss: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


func is_targetable() -> bool:
	return _state != null and _state.is_targetable()


func get_hp_fraction() -> float:
	return _state.get_hp_fraction()


func get_max_hp() -> float:
	return _state.get_max_hp()


func get_phase() -> BossPhase.Phase:
	return _state.get_phase()


## Der Domain-Zustand (nur lesen; ändern darf ihn allein die Szene über `advance`, `take_damage` und
## `heal_on_player_miss`).
func get_state() -> WarlockBossState:
	return _state


## Der Körper des Boss (die Szene legt ihn selbst an, damit er die Config des Boss bekommt).
func get_body() -> WarlockBody:
	return _body


## Zeigt die Hitboxen aller Teile (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	_debug_overlay.visible = should_show
	if should_show and _state != null and _last_player != null:
		_debug_overlay.show_shapes(_state, _last_player, _last_arena_size)


func is_debug_visible() -> bool:
	return _is_debug_visible


## Körper und Leiste auf die Position des Boss, der Körper in seinem Zustand.
func _sync_body_and_bar() -> void:
	var animation := _state.get_animation()
	_body.position = _state.get_position()
	_body.show_state(
		animation.state,
		animation.facing_right,
		_state.is_holding_first_frame(),
		animation.consume_restart(),
		animation.is_cast_held
	)
	var opacity := _state.get_rotating_beams_ability().get_boss_opacity()
	_body.modulate = Color(1.0, 1.0, 1.0, opacity)
	_health_bar.visible = opacity > 0.0
	_health_bar.position = _state.get_position()
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())


## Die Feuerwand: Die Ansicht folgt dem Zustand der Domain; beim Losfahren wackelt die Kamera.
func _sync_sweep_wall_view(arena_size: Vector2) -> void:
	var wall := _state.get_sweep_wall_ability()
	if _sweep_wall_view.get_arena_size() != arena_size:
		_sweep_wall_view.setup(gameplay_config.sweep_wall, arena_size)
	_sweep_wall_view.show_wall(wall)
	if wall.consume_sweep_started():
		shake_requested.emit(
			gameplay_config.sweep_wall.screen_shake_px, gameplay_config.sweep_wall.screen_shake_ms
		)


## Das Strahlenkreuz: Die Ansicht folgt dem Zustand der Domain; der Körper blendet mit aus und ein.
func _sync_rotating_beams_view(arena_size: Vector2) -> void:
	var beams := _state.get_rotating_beams_ability()
	if _beams_view.get_arena_size() != arena_size:
		_beams_view.setup(gameplay_config.rotating_beams, arena_size)
	_beams_view.show_beams(beams, _state.get_position(), arena_size)


## Die Kugeln der Domain als Ansichten aus dem Pool, dazu Blitz beim Abschuss und Einschlag.
func _sync_orb_views() -> void:
	var orb_ability := _state.get_orb_ability()
	var alive_ids: Dictionary[int, bool] = {}
	for orb in orb_ability.get_orbs():
		alive_ids[orb.id] = true
		var view: ArcaneOrbView = _orb_views.get(orb.id)
		if view == null:
			view = _acquire_orb_view()
			_orb_views[orb.id] = view
		view.show_orb(orb)
	for orb_id: int in _orb_views.keys():
		if alive_ids.has(orb_id):
			continue
		var released_view := _orb_views[orb_id]
		released_view.release()
		_orb_pool.append(released_view)
		_orb_views.erase(orb_id)

	for origin in orb_ability.consume_shot_origins():
		_play_orb_effect(origin).play_muzzle_flash(gameplay_config.arcane_orb, _orb_art)
	for hit_position in orb_ability.consume_hit_positions():
		_play_orb_effect(hit_position).play_impact(gameplay_config.arcane_orb, _orb_art)


## Eine freie Ansicht aus dem Pool, sonst eine neue.
func _acquire_orb_view() -> ArcaneOrbView:
	if not _orb_pool.is_empty():
		return _orb_pool.pop_back()
	var view := orb_view_scene.instantiate() as ArcaneOrbView
	view.setup(gameplay_config.arcane_orb, _orb_art)
	_orbs.add_child(view)
	return view


func _play_orb_effect(effect_position: Vector2) -> ArcaneOrbEffect:
	var effect := orb_effect_scene.instantiate() as ArcaneOrbEffect
	effect.position = effect_position
	_orb_effects.add_child(effect)
	return effect


func _sync_bolt_views() -> void:
	var alive_ids: Dictionary[int, bool] = {}
	for bolt in _state.get_bolt_ability().get_bolts():
		alive_ids[bolt.id] = true
		var view: WarlockBoltView = _bolt_views.get(bolt.id)
		if view == null:
			view = bolt_view_scene.instantiate() as WarlockBoltView
			view.setup(bolt, _effect_frames, visual_config)
			_bolts.add_child(view)
			_bolt_views[bolt.id] = view
			continue
		view.sync_to_bolt()
	_remove_stale_views(_bolt_views, alive_ids)


func _sync_wave_views() -> void:
	var wave_ability := _state.get_wave_ability()
	var alive_ids: Dictionary[int, bool] = {}
	for wave in wave_ability.get_waves():
		alive_ids[wave.id] = true
		var view: WarlockWaveView = _wave_views.get(wave.id)
		if view == null:
			view = wave_view_scene.instantiate() as WarlockWaveView
			view.setup(visual_config)
			_waves.add_child(view)
			_wave_views[wave.id] = view
		view.show_wave(
			wave.get_position(),
			wave.travel_angle_rad,
			wave.get_length_px(gameplay_config.wave),
			gameplay_config.wave.thickness_px
		)
	_remove_stale_views(_wave_views, alive_ids)


## Säulen und Ausklingen liegen im selben Behälter (nach y sortiert).
func _sync_pillar_views() -> void:
	var pillar_ability := _state.get_pillar_ability()
	var alive_zone_ids: Dictionary[int, bool] = {}
	for zone in pillar_ability.get_zones():
		alive_zone_ids[zone.id] = true
		var view: WarlockPillarView = _zone_views.get(zone.id)
		if view == null:
			view = _add_pillar_view(_zone_views, zone.id)
		view.show_zone(zone)
	_remove_stale_views(_zone_views, alive_zone_ids)

	var alive_fade_out_ids: Dictionary[int, bool] = {}
	for fade_out in pillar_ability.get_fade_outs():
		alive_fade_out_ids[fade_out.id] = true
		var view: WarlockPillarView = _fade_out_views.get(fade_out.id)
		if view == null:
			view = _add_pillar_view(_fade_out_views, fade_out.id)
		view.show_fade_out(fade_out)
	_remove_stale_views(_fade_out_views, alive_fade_out_ids)


func _add_pillar_view(views: Dictionary[int, Node2D], view_id: int) -> WarlockPillarView:
	var view := pillar_view_scene.instantiate() as WarlockPillarView
	view.setup(_effect_frames, visual_config)
	_pillars.add_child(view)
	views[view_id] = view
	return view


## Räumt jede Ansicht ab, deren Nummer nicht mehr in der Domain steht. `remove_child` vor
## `queue_free`: Der Knoten ist sofort aus dem Behälter (er wird erst am Ende des Bildes
## freigegeben).
func _remove_stale_views(views: Dictionary[int, Node2D], alive_ids: Dictionary[int, bool]) -> void:
	for view_id: int in views.keys():
		if alive_ids.has(view_id):
			continue
		_free_view(views[view_id])
		views.erase(view_id)


func _free_view(view: Node2D) -> void:
	view.get_parent().remove_child(view)
	view.queue_free()


## Die Wut beginnt (einmal je Kampf): Der Körper blitzt, bekommt seinen Farbton und zaubert
## schneller; die Arena lässt die Kamera wackeln (`enraged`).
func _announce_enrage() -> void:
	_has_announced_enrage = true
	var phases := gameplay_config.phases
	_body.show_enrage(
		phases.enrage_tint,
		phases.enrage_flash_color,
		phases.enrage_screen_shake_ms,
		phases.enrage_cast_speed_multiplier
	)
	enraged.emit(phases.enrage_screen_shake_px, phases.enrage_screen_shake_ms)


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.play_death()
	_release_all_orb_views()
	_sweep_wall_view.hide_wall()
	_beams_view.hide_beams()
	_free_all_views(_bolt_views)
	_free_all_views(_wave_views)
	_free_all_views(_zone_views)
	_free_all_views(_fade_out_views)
	defeated.emit()


func _release_all_orb_views() -> void:
	for orb_id: int in _orb_views.keys():
		_orb_views[orb_id].release()
		_orb_pool.append(_orb_views[orb_id])
	_orb_views.clear()


func _free_all_views(views: Dictionary[int, Node2D]) -> void:
	for view_id: int in views.keys():
		_free_view(views[view_id])
	views.clear()
