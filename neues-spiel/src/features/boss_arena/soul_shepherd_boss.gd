class_name SoulShepherdBoss
extends BossCharacter
## Der Seelenhirte als Szene, der dritte Boss (PRD Boss3_Seelenhirte, neu, ohne Vorbild in TheIdle):
## Sie besitzt den Domain-Zustand (`SoulShepherdState`), führt ihn jeden Frame weiter und hält ihre
## Ansichten nach: den Körper (`SoulShepherdBody`), die Lebensleiste, je Knochenspeer und Grabfeld
## eine Ansicht aus einem Pool und das Debug-Overlay. Die Wurzel sitzt im Ursprung der Arena.
##
## Anders als Warlock und Deathknight heilt er bei Fehlschüssen nicht, bremst die Heilung der Figur
## (Seelenkälte, Seelenbrand) und skaliert den Schaden seiner Mechaniken mit dem Profil der Figur,
## das die Arena vor `begin` übergibt. Ebenen von unten nach oben: Grabfelder, Körper, Speere und
## ihre Effekte, Lebensleiste, Debug.

## Alle Spielzahlen: Leben, Phasen, Bewegung, Skalierung, Knochenspeer, Grabfeld.
@export var gameplay_config: SoulShepherdGameplayConfig
## Optik: Körper, Clips, Lebensleiste, Effekte, Debug-Farben.
@export var visual_config: SoulShepherdVisualConfig
## Die Szene eines Knochenspeers (`ArcaneOrbView`).
@export var spear_view_scene: PackedScene
## Die Szene eines kurzen Effekts des Speers (`ArcaneOrbEffect`): Einschlag und Blitz.
@export var spear_effect_scene: PackedScene

var _state: SoulShepherdState = null
## Das Profil der Figur; ohne Übergabe der Stand ohne Ausrüstung (beide Verhältnisse 1).
var _profile: PlayerCombatProfile = PlayerCombatProfile.create(1.0, 1.0, 1.0, 1.0)
var _spear_arts: Array[ArcaneOrbArt] = []
## Je Phase die Ansichten ihrer Speere nach Nummer (die Nummern zählen je Phase) und ihr Pool.
var _spear_views: Array[Dictionary] = []
var _spear_pools: Array[Array] = []
var _grave_art: GraveFieldArt = null
var _grave_views: Dictionary[int, GraveFieldView] = {}
var _grave_pool: Array[GraveFieldView] = []
var _is_debug_visible: bool = false
var _has_announced_defeat: bool = false

@onready var _body: SoulShepherdBody = %Body
@onready var _grave_fields: Node2D = %GraveFields
@onready var _spears: Node2D = %Spears
@onready var _spear_effects: Node2D = %SpearEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: SoulShepherdDebugOverlay = %DebugOverlay


func _ready() -> void:
	rng.randomize()
	_body.setup(visual_config)
	_health_bar.setup(visual_config.health_bar)
	_debug_overlay.setup(visual_config)
	_grave_art = GraveFieldArt.build(
		visual_config.grave_field_look, gameplay_config.grave_field.radius
	)
	for spear_config in gameplay_config.bone_spear:
		_spear_arts.append(ArcaneOrbArt.build(spear_config))
		_spear_views.append({})
		_spear_pools.append([])


## Beginnt den Kampf: voller Leben in Phase 1 auf dieser Position; der Schaden der Mechaniken
## richtet sich nach dem Profil, das bis dahin übergeben wurde.
func begin(start_position: Vector2) -> void:
	_state = SoulShepherdState.create(gameplay_config, visual_config, start_position, _profile)
	_sync_body_and_bar()


func set_player_profile(profile: PlayerCombatProfile) -> void:
	_profile = profile


## Ein Frame des Bosses: Gibt den Schaden an der Figur zurück. Besiegt oder nicht begonnen: nichts.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	var damage_to_player := _state.advance(delta_ms, player, arena_size, rng)
	_sync_body_and_bar()
	_sync_spear_views()
	_sync_grave_views()
	if _is_debug_visible:
		_debug_overlay.show_shapes(_state.get_hitbox(), _state.get_grave_field().get_zones())
	return damage_to_player


## Schaden am Boss. Bei 0 Leben ist er besiegt: Der Körper stirbt, Speere und Felder verschwinden,
## `defeated` wird gemeldet (einmal).
func take_damage(amount: float) -> void:
	if _state == null:
		return
	_state.take_damage(amount)
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())
	if _state.is_defeated() and not _has_announced_defeat:
		_announce_defeat()


## Der Seelenhirte heilt bei Fehlschüssen nicht (PRD Abschnitt 0).
func heal_on_player_miss(_miss_count: int) -> void:
	pass


func heals_on_player_miss() -> bool:
	return false


## Seelenkälte und Seelenbrand: der Faktor auf die Heilung der Figur.
func get_player_healing_multiplier() -> float:
	if _state == null:
		return 1.0
	return _state.get_player_healing_multiplier()


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


func get_hp_fraction() -> float:
	return _state.get_hp_fraction()


func get_max_hp() -> float:
	return _state.get_max_hp()


## Der Domain-Zustand (nur lesen).
func get_state() -> SoulShepherdState:
	return _state


func get_body() -> SoulShepherdBody:
	return _body


func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	_debug_overlay.visible = should_show
	if should_show and _state != null:
		_debug_overlay.show_shapes(_state.get_hitbox(), _state.get_grave_field().get_zones())


func _sync_body_and_bar() -> void:
	var animation := _state.get_animation()
	_body.position = _state.get_position()
	_body.show_state(animation.state, animation.facing_right, animation.consume_restart())
	_health_bar.position = _state.get_position()
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())


## Die Speere jeder Phase als Ansichten aus dem Pool, dazu Blitz beim Abschuss und Einschlag.
func _sync_spear_views() -> void:
	var spears := _state.get_spears()
	for index in spears.size():
		var spear := spears[index]
		var views: Dictionary = _spear_views[index]
		var alive_ids: Dictionary[int, bool] = {}
		for orb in spear.get_orbs():
			alive_ids[orb.id] = true
			if not views.has(orb.id):
				views[orb.id] = _acquire_spear_view(index)
			(views[orb.id] as ArcaneOrbView).show_orb(orb)
		for orb_id: int in views.keys():
			if alive_ids.has(orb_id):
				continue
			var released := views[orb_id] as ArcaneOrbView
			released.release()
			_spear_pools[index].append(released)
			views.erase(orb_id)
		var spear_config := gameplay_config.bone_spear[index]
		for origin in spear.consume_shot_origins():
			_play_spear_effect(origin).play_muzzle_flash(spear_config, _spear_arts[index])
		for hit_position in spear.consume_hit_positions():
			_play_spear_effect(hit_position).play_impact(spear_config, _spear_arts[index])


## Eine freie Ansicht aus dem Pool dieser Phase, sonst eine neue mit der Optik der Phase.
func _acquire_spear_view(phase_index: int) -> ArcaneOrbView:
	var pool := _spear_pools[phase_index]
	if not pool.is_empty():
		return pool.pop_back() as ArcaneOrbView
	var view := spear_view_scene.instantiate() as ArcaneOrbView
	view.setup(gameplay_config.bone_spear[phase_index], _spear_arts[phase_index])
	_spears.add_child(view)
	return view


func _play_spear_effect(effect_position: Vector2) -> ArcaneOrbEffect:
	var effect := spear_effect_scene.instantiate() as ArcaneOrbEffect
	effect.position = effect_position
	_spear_effects.add_child(effect)
	return effect


## Die Grabfelder der Domain als Ansichten aus dem Pool.
func _sync_grave_views() -> void:
	var grave_field := _state.get_grave_field()
	var alive_ids: Dictionary[int, bool] = {}
	for zone in grave_field.get_zones():
		alive_ids[zone.id] = true
		if not _grave_views.has(zone.id):
			_grave_views[zone.id] = _acquire_grave_view()
		_grave_views[zone.id].show_zone(zone, grave_field.get_warning_progress(zone))
	for zone_id: int in _grave_views.keys():
		if alive_ids.has(zone_id):
			continue
		_grave_views[zone_id].release()
		_grave_pool.append(_grave_views[zone_id])
		_grave_views.erase(zone_id)


func _acquire_grave_view() -> GraveFieldView:
	if not _grave_pool.is_empty():
		return _grave_pool.pop_back()
	var view := GraveFieldView.new()
	view.setup(visual_config.grave_field_look, _grave_art, gameplay_config.grave_field.radius)
	_grave_fields.add_child(view)
	return view


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.play_death()
	for index in _spear_views.size():
		var views: Dictionary = _spear_views[index]
		for orb_id: int in views.keys():
			(views[orb_id] as ArcaneOrbView).release()
			_spear_pools[index].append(views[orb_id])
		views.clear()
	for zone_id: int in _grave_views.keys():
		_grave_views[zone_id].release()
	_grave_views.clear()
	defeated.emit()
