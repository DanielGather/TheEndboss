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
## Die Szene einer kleinen Lebensleiste (`EntityHealthBar`) für die Opferseele.
@export var health_bar_scene: PackedScene
## Die Szene einer Schadens- oder Heilzahl (`DamageNumber`), für die Heilung durch eine Seele.
@export var damage_number_scene: PackedScene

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
var _soul_art: SoulArt = null
var _portal_views: Array[SoulPortalView] = []
var _soul_views: Dictionary[int, SoulView] = {}
var _soul_pool: Array[SoulView] = []
var _last_player: CircleHitbox = null
var _is_debug_visible: bool = false
var _has_announced_defeat: bool = false

@onready var _body: SoulShepherdBody = %Body
@onready var _grave_fields: Node2D = %GraveFields
@onready var _spears: Node2D = %Spears
@onready var _spear_effects: Node2D = %SpearEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: SoulShepherdDebugOverlay = %DebugOverlay
@onready var _soul_portals: Node2D = %SoulPortals
@onready var _souls: Node2D = %Souls
@onready var _soul_effects: Node2D = %SoulEffects
@onready var _numbers: Node2D = %Numbers
@onready var _hunger_badge: SoulHungerBadge = %HungerBadge
@onready var _soulburn_badge: SoulburnBadge = %SoulburnBadge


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
	_soul_art = SoulArt.build(visual_config.soul_look)
	_hunger_badge.setup(visual_config.status_look)
	_soulburn_badge.setup(visual_config.status_look, _soul_art)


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
	_last_player = player
	var hp_before := _state.get_hp()
	var damage_to_player := _state.advance(delta_ms, player, arena_size, rng)
	_sync_body_and_bar()
	_sync_spear_views()
	_sync_grave_views()
	_sync_souls(_state.get_hp() - hp_before)
	_sync_status()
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


## Der Boss und die fliegenden Opferseelen; besiegt oder nicht begonnen: keine.
func get_targets() -> Array[CombatTarget]:
	if _state == null or _state.is_defeated():
		return []
	return _state.get_targets(BOSS_TARGET_ID)


## Schaden am Boss (seine Nummer) oder an einer Opferseele (ihre Nummer).
func take_damage_on(target_id: int, amount: float) -> void:
	if _state == null:
		return
	if target_id == BOSS_TARGET_ID:
		take_damage(amount)
		return
	_state.take_damage_on(target_id, amount, BOSS_TARGET_ID)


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


## Portale, Seelen, ihr Tod und ihre Ankunft. `healed` ist die Heilung des Bosses in diesem Frame
## (nur eine Ankunft heilt ihn).
func _sync_souls(healed: float) -> void:
	var souls := _state.get_souls()
	var portal_ms := gameplay_config.sacrifice_soul.portal_s * 1000.0
	var alive_ids: Dictionary[int, bool] = {}
	for soul in souls.get_souls():
		if soul.state == SacrificeSoul.State.PORTAL:
			var progress := 1.0 - soul.portal_remaining_ms / portal_ms
			_portal_view_for(soul.id).show_portal(soul, progress)
			continue
		alive_ids[soul.id] = true
		_close_portal_of(soul.id)
		if not _soul_views.has(soul.id):
			_soul_views[soul.id] = _acquire_soul_view()
		_soul_views[soul.id].show_soul(soul, _state.get_position())
	for soul_id: int in _soul_views.keys():
		if alive_ids.has(soul_id):
			continue
		_soul_views[soul_id].release()
		_soul_pool.append(_soul_views[soul_id])
		_soul_views.erase(soul_id)
	var look := visual_config.soul_look
	for death_position in souls.consume_deaths():
		_soul_effects.add_child(SoulEffects.death(look, _soul_art, death_position))
	for arrival_position in souls.consume_arrivals():
		_announce_arrival(look, healed)


## Eine Seele ist angekommen: Ring auf den Boss, grüne Heilzahl, Kamerawackeln.
func _announce_arrival(look: SoulLook, healed: float) -> void:
	var boss_position := _state.get_position()
	_soul_effects.add_child(
		SoulEffects.arrival(look, _soul_art, boss_position, gameplay_config.hitbox_radius)
	)
	if healed > 0.0:
		var number := damage_number_scene.instantiate() as DamageNumber
		number.show_number(boss_position, healed, DamageNumberKind.Kind.HEAL)
		_numbers.add_child(number)
	shake_requested.emit(look.arrival_shake_px, look.arrival_shake_ms)


## Seelenhunger am Boss (Zähler, Tönung, kreisende Funken) und Seelenbrand an der Figur.
func _sync_status() -> void:
	var status := visual_config.status_look
	var stacks := _state.get_hunger_stacks()
	_hunger_badge.show_stacks(stacks, _state.get_position())
	_body.modulate = Color.WHITE.lerp(
		status.hunger_tint_color, minf(1.0, status.hunger_tint_per_stack * stacks)
	)
	if _last_player != null:
		_soulburn_badge.show_burn(_last_player.center, _state.get_soulburn().get_remaining_ms())


## Die Ansicht des Portals dieser Seele: die schon gezeigte, sonst eine freie aus dem Pool.
func _portal_view_for(soul_id: int) -> SoulPortalView:
	var free_view: SoulPortalView = null
	for view in _portal_views:
		if view.get_soul_id() == soul_id and view.visible:
			return view
		if free_view == null and view.is_free():
			free_view = view
	if free_view != null:
		return free_view
	var new_view := SoulPortalView.new()
	new_view.setup(visual_config.portal_look, _soul_art)
	_soul_portals.add_child(new_view)
	_portal_views.append(new_view)
	return new_view


## Die Seele ist aufgetaucht: Ihr Portal schließt sich.
func _close_portal_of(soul_id: int) -> void:
	for view in _portal_views:
		if view.get_soul_id() == soul_id:
			view.close()


func _acquire_soul_view() -> SoulView:
	if not _soul_pool.is_empty():
		return _soul_pool.pop_back()
	var view := SoulView.new()
	view.setup(visual_config.soul_look, _soul_art, health_bar_scene)
	_souls.add_child(view)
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
	for soul_id: int in _soul_views.keys():
		_soul_views[soul_id].release()
	_soul_views.clear()
	for view in _portal_views:
		view.release()
	_hunger_badge.visible = false
	_soulburn_badge.visible = false
	defeated.emit()
