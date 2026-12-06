# gdlint: disable=max-public-methods
class_name SoulShepherdBoss
extends BossCharacter
## Der Seelenhirte als Szene, der dritte Boss (PRD Boss3_Seelenhirte, neu, ohne Vorbild in TheIdle):
## Sie besitzt den Domain-Zustand (`SoulShepherdState`), führt ihn jeden Frame weiter und hält ihre
## Ansichten nach: den Körper (`SoulShepherdBody`), die Lebensleiste, je Knochenspeer und Grabfeld
## eine Ansicht aus einem Pool und das Debug-Overlay. Die Wurzel sitzt im Ursprung der Arena.
##
## Anders als Warlock und Deathknight heilt er bei Fehlschüssen nicht, bremst die Heilung der Figur
## (Seelenkälte, Seelenbrand) und skaliert den Schaden seiner Mechaniken mit dem Profil der Figur,
## das die Arena vor `begin` übergibt. In der Seelenernte zeigt er Anker mit Bändern, Zauberleiste,
## Arena-Färbung und Schutzring und wehrt Treffer mit „Immun“ ab (`deflect_hit`). Ab Phase 2 hält
## das Knochengefängnis die Figur fest (`get_player_constraint`), und Schildträger machen
## Kontaktschaden (`get_contact_hitboxes`). Ab Phase 3 und in Ernte II fährt die Seelenflut (die
## Ansicht der Feuerwand mit eigener Config); im Berserker ist der Boss rot getönt, eine rote Leiste
## läuft. Ebenen von unten nach oben: Arena-Färbungen, Grabfelder, Portale, Anker, Gefängnis,
## Schildträger, Körper, Seelen, Seelenflut, Speere, Blitze und ihre Effekte, Lebensleiste,
## Ernte- und Berserker-Ansicht, Zähler, Zahlen, Debug.
##
## Mit allen Funktionen der `BossCharacter`-Schnittstelle hat die Klasse mehr als 20 öffentliche
## Funktionen (gdlint-Regel hier abgeschaltet, wie in `SoulShepherdState`).

## Was die Debug-Tasten im Kampf gegen ihn auslösen (PRD Abschnitt 13); „Spieler unverwundbar“
## schaltet die Arena.
enum DebugTrigger {
	## Ein Portal der Opferseele jetzt.
	SOUL,
	## Ein Knochengefängnis jetzt.
	CAGE,
	## Ein Schildträger jetzt.
	BEARER,
	## Eine Seelenflut jetzt.
	FLOOD,
	## Die nächste Seelenernte (das Leben sinkt auf ihre Schwelle).
	HARVEST,
	## Phase 3 ohne Ernte.
	PHASE_THREE,
	## Der Berserker jetzt.
	BERSERK,
}

## Der Immun-Schimmer auf dem Körper (PRD 9.5).
const IMMUNE_SHIMMER_SHADER: Shader = preload(
	"res://src/features/boss_arena/soul_shepherd/immune_shimmer.gdshader"
)
## Schlüssel eines Seelenblitzes: Anker-Nummer mal diesem Faktor plus Nummer des Blitzes (die
## Blitze eines Ankers zählen je Anker ab 1 und bleiben weit darunter).
const BOLT_KEY_FACTOR: int = 100000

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
## Texte des Regeln-Fensters, Ansagen und Töne.
@export var ui_config: SoulShepherdUiConfig

var _state: SoulShepherdState = null
## Ansagen und Töne (entsteht mit `begin`).
var _cues: SoulShepherdCues = null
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
var _anchor_views: Dictionary[int, AnchorView] = {}
var _anchor_pool: Array[AnchorView] = []
var _band_material: ShaderMaterial = null
var _bolt_art: ArcaneOrbArt = null
## Die Seelenblitze aller Anker nach Schlüssel (Anker-Nummer × `BOLT_KEY_FACTOR` + Blitz-Nummer).
var _bolt_views: Dictionary[int, ArcaneOrbView] = {}
var _bolt_pool: Array[ArcaneOrbView] = []
## Der Immun-Schimmer auf dem Körper (`null` ohne Shader: dann nur der Schutzring).
var _shimmer: ShaderMaterial = null
var _last_player: CircleHitbox = null
var _last_arena_size: Vector2 = Vector2.ZERO
var _is_debug_visible: bool = false
var _has_announced_defeat: bool = false

@onready var _body: SoulShepherdBody = %Body
@onready var _grave_fields: Node2D = %GraveFields
@onready var _spears: Node2D = %Spears
@onready var _spear_effects: Node2D = %SpearEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: SoulShepherdDebugOverlay = %DebugOverlay
@onready var _debug_line: Label = %DebugLine
@onready var _soul_portals: Node2D = %SoulPortals
@onready var _souls: Node2D = %Souls
@onready var _soul_effects: Node2D = %SoulEffects
@onready var _numbers: Node2D = %Numbers
@onready var _hunger_badge: SoulHungerBadge = %HungerBadge
@onready var _soulburn_badge: SoulburnBadge = %SoulburnBadge
@onready var _anchors: Node2D = %Anchors
@onready var _bolts: Node2D = %Bolts
@onready var _harvest_view: HarvestView = %HarvestView
@onready var _harvest_tint: AreaTelegraph = %HarvestTint
@onready var _cage_view: CageView = %Cage
@onready var _bearer_layer: ShieldBearerLayer = %ShieldBearers
@onready var _flood_view: SweepWallView = %SoulFlood
@onready var _berserk_view: BerserkView = %BerserkView
@onready var _berserk_tint: AreaTelegraph = %BerserkTint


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
	_setup_harvest_art()
	_cage_view.setup(
		visual_config.cage_look, gameplay_config.bone_cage, _soul_art, health_bar_scene
	)
	_cage_view.shake_requested.connect(shake_requested.emit)
	_bearer_layer.setup(visual_config.shield_bearer_look, _soul_art, health_bar_scene)
	_berserk_view.setup(visual_config.status_look, _berserk_tint, health_bar_scene)


## Beginnt den Kampf: voller Leben in Phase 1 auf dieser Position; der Schaden der Mechaniken
## richtet sich nach dem Profil, das bis dahin übergeben wurde.
func begin(start_position: Vector2) -> void:
	_state = SoulShepherdState.create(
		gameplay_config,
		visual_config,
		start_position,
		_profile,
		tier_modifiers.target_hp_multiplier
	)
	_cues = SoulShepherdCues.create(ui_config)
	_sync_body_and_bar()


func set_player_profile(profile: PlayerCombatProfile) -> void:
	_profile = profile


## Ein Frame des Bosses: Gibt den Schaden an der Figur zurück. Besiegt oder nicht begonnen: nichts.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	_last_player = player
	_last_arena_size = arena_size
	var hp_before := _state.get_hp()
	var damage_to_player := _state.advance(delta_ms, player, arena_size, rng)
	_sync_body_and_bar()
	_sync_spear_views()
	_sync_grave_views()
	_sync_souls(_state.get_hp() - hp_before)
	_sync_harvest()
	_cage_view.sync(_state.get_bone_cage())
	_bearer_layer.sync(_state.get_shield_bearers(), player.center, _state.get_position())
	_sync_flood(arena_size)
	_sync_berserk(arena_size)
	_sync_status()
	for text in _cues.observe(_state):
		announced.emit(text)
	if _is_debug_visible:
		_show_debug_shapes()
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


## Der Boss, die fliegenden Opferseelen, Anker, Käfig und Schildträger; besiegt oder nicht
## begonnen: keine.
func get_targets() -> Array[CombatTarget]:
	if _state == null or _state.is_defeated():
		return []
	return _state.get_targets(BOSS_TARGET_ID)


## Schaden am Boss (seine Nummer) oder an einem anderen Ziel (seine Nummer).
func take_damage_on(target_id: int, amount: float) -> void:
	if _state == null:
		return
	if target_id == BOSS_TARGET_ID:
		take_damage(amount)
		return
	_state.take_damage_on(target_id, amount, BOSS_TARGET_ID)


## Das Leben des Boss oder eines Nebenziels (Seele, Anker, Käfig, Schildträger).
func _get_target_life(target_id: int) -> float:
	if _state == null:
		return 0.0
	return _state.get_target_life(target_id, BOSS_TARGET_ID)


## Der Boss nimmt erschöpft mehr Schaden; seine Nebenziele immer den vollen.
func get_damage_taken_multiplier(target_id: int) -> float:
	if _state == null or target_id != BOSS_TARGET_ID:
		return 1.0
	return _state.get_damage_taken_multiplier()


## Während er für die Seelenernte verschwindet, ist er kein Ziel und macht keinen Kontaktschaden.
func is_targetable() -> bool:
	return _state == null or _state.is_targetable()


## Immun (Seelenernte) wehrt er Treffer auf sich ab: Funken am Schutzring, Text „Immun“. Andere
## Ziele wehren nichts ab; trifft ein Feuerball die Käfigwand, blitzt dort ihre Seite auf.
func deflect_hit(target_id: int, hit_position: Vector2) -> String:
	if _state == null:
		return ""
	var cage := _state.get_bone_cage().get_cage()
	if cage != null and cage.id == target_id:
		_cage_view.flash_at(hit_position)
	if target_id != BOSS_TARGET_ID or not _state.is_immune():
		return ""
	var look := visual_config.harvest_look
	var boss_position := _state.get_position()
	var direction := (hit_position - boss_position).normalized()
	_harvest_view.deflect(boss_position + direction * look.immune_ring_radius)
	return look.immune_text


## Das Knochengefängnis hält die Figur im Käfig (`null`: frei).
func get_player_constraint() -> PlayerConstraint:
	if _state == null:
		return null
	return _state.get_player_constraint()


## Kontaktschaden machen der Boss (solange er ein Ziel ist) und die Schildträger.
func get_contact_hitboxes() -> Array[CircleHitbox]:
	if _state == null:
		return []
	return _state.get_contact_hitboxes()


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


## Löst eine Mechanik sofort aus (Debug-Tasten, nur im Debug-Build): Abklingzeit und Phase zählen
## nicht, die Sperren schon (lebende Seele, Ernte, Abstandsregel); Abgeschaltetes bleibt aus.
func trigger_debug(trigger: DebugTrigger) -> void:
	if _state == null or _state.is_defeated():
		return
	match trigger:
		DebugTrigger.SOUL:
			_state.get_souls().request_spawn()
		DebugTrigger.CAGE:
			_state.get_bone_cage().request_cast()
		DebugTrigger.BEARER:
			_state.get_shield_bearers().request_call()
		DebugTrigger.FLOOD:
			_state.request_flood()
		DebugTrigger.HARVEST:
			_state.force_next_harvest()
		DebugTrigger.PHASE_THREE:
			_state.force_phase_three()
		DebugTrigger.BERSERK:
			_state.get_berserk().request_start()


## Das Regeln-Fenster mit drei Seiten (die Seite „Ausrüstung“ steht im „i“ der Boss-Auswahl).
func build_rules_info() -> DungeonInfoData:
	return SoulShepherdInfoBuilder.build(gameplay_config, ui_config)


## Die Schaffbarkeits-Prüfung mit den Grundwerten der Config (nicht den skalierten des Zustands).
func find_feasibility_problems(baseline: PlayerBaseline) -> Array[String]:
	return SoulShepherdFeasibility.find_problems(gameplay_config, baseline)


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


## Der Boss nach dem Sieg und jede getötete Opferseele und jeder Schildträger.
func get_kill_count() -> int:
	if _state == null:
		return 0
	return super.get_kill_count() + _state.get_killed_add_count()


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
		_show_debug_shapes()


## Die Formen der Domain im Debug-Overlay: Boss, Grabfelder, alle Ziele, Sprengradius,
## Wachpunkte und die fahrende Seelenflut mit ihrem überstrichenen Bereich.
func _show_debug_shapes() -> void:
	var markers: Array[CircleHitbox] = []
	var cage := _state.get_bone_cage().get_cage()
	if cage != null:
		markers.append(CircleHitbox.create(cage.center, gameplay_config.bone_cage.blast_radius))
	var bearers := _state.get_shield_bearers()
	var guards: Array[CombatTarget] = []
	if _last_player != null:
		guards = bearers.get_targets()
	for index in guards.size():
		var guard_point := bearers.get_guard_point(
			index, guards.size(), _state.get_position(), _last_player.center, _last_arena_size
		)
		markers.append(CircleHitbox.create(guard_point, visual_config.debug_line_width_px * 3.0))
	var boxes: Array[ObbShape] = []
	var flood := _state.get_soul_flood()
	var wall_box := flood.get_wall_box(_last_arena_size)
	if wall_box != null:
		boxes.append(wall_box)
		boxes.append(flood.get_swept_box())
	_debug_overlay.show_shapes(
		_state.get_hitbox(),
		_state.get_grave_field().get_zones(),
		_state.get_targets(BOSS_TARGET_ID),
		markers,
		boxes
	)
	_debug_line.text = SoulShepherdDebugLine.build(_state, gameplay_config, _profile)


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


## Eine Seele ist angekommen: Ring auf den Boss, grüne Heilzahl, Kamerawackeln, Ton.
func _announce_arrival(look: SoulLook, healed: float) -> void:
	AudioService.play(SoundEvent.Id.SOUL_ARRIVED)
	var boss_position := _state.get_position()
	_soul_effects.add_child(
		SoulEffects.arrival(look, _soul_art, boss_position, gameplay_config.hitbox_radius)
	)
	if healed > 0.0:
		var number := damage_number_scene.instantiate() as DamageNumber
		number.show_number(boss_position, healed, DamageNumberKind.Kind.HEAL)
		_numbers.add_child(number)
	shake_requested.emit(look.arrival_shake_px, look.arrival_shake_ms)


## Die Seelenflut: Die Ansicht folgt der Domain; beim Losfahren wackelt die Kamera.
func _sync_flood(arena_size: Vector2) -> void:
	var flood_config := gameplay_config.soul_flood
	if _flood_view.get_arena_size() != arena_size:
		_flood_view.setup(flood_config, arena_size)
	var flood := _state.get_soul_flood()
	_flood_view.show_wall(flood)
	if flood.consume_sweep_started():
		shake_requested.emit(flood_config.screen_shake_px, flood_config.screen_shake_ms)


## Der Berserker: Leiste, Arena-Färbung und Blitz; beim Start wackelt die Kamera.
func _sync_berserk(arena_size: Vector2) -> void:
	var berserk := _state.get_berserk()
	if berserk.consume_started():
		var status := visual_config.status_look
		shake_requested.emit(status.berserk_shake_px, status.berserk_shake_ms)
	_berserk_view.show_berserk(berserk, _state.get_position(), arena_size)


## Seelenhunger am Boss (Zähler, Tönung, kreisende Funken), die rote Tönung des Berserkers und
## Seelenbrand an der Figur.
func _sync_status() -> void:
	var status := visual_config.status_look
	var stacks := _state.get_hunger_stacks()
	_hunger_badge.show_stacks(stacks, _state.get_position())
	var tint := Color.WHITE.lerp(
		status.hunger_tint_color, minf(1.0, status.hunger_tint_per_stack * stacks)
	)
	var brightness := 1.0
	if _state.get_stance() == SoulShepherdState.Stance.EXHAUSTED:
		brightness = visual_config.harvest_look.exhausted_brightness
	var body_color := Color(tint.r * brightness, tint.g * brightness, tint.b * brightness)
	if _state.get_stance() == SoulShepherdState.Stance.BERSERK:
		body_color *= status.berserk_body_color
	_body.modulate = body_color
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


## Was alle Anker, Blitze und der Schimmer teilen (einmal gebaut).
func _setup_harvest_art() -> void:
	var anchor_look := visual_config.anchor_look
	_band_material = ShaderMaterial.new()
	_band_material.shader = SoulArt.CALL_LINE_SHADER
	# Der Shader rechnet in Wiederholungen der Textur, die Config in Einheiten pro Sekunde.
	var stripe_period := anchor_look.band_stripe_length + anchor_look.band_stripe_gap
	_band_material.set_shader_parameter(
		&"scroll_speed", anchor_look.band_scroll_speed / stripe_period
	)
	_bolt_art = ArcaneOrbArt.build(gameplay_config.soul_harvest.anchor_bolt)
	_harvest_view.setup(visual_config.harvest_look, anchor_look, _soul_art, _harvest_tint)
	var look := visual_config.harvest_look
	if not look.use_shader:
		return
	_shimmer = ShaderMaterial.new()
	_shimmer.shader = IMMUNE_SHIMMER_SHADER
	_shimmer.set_shader_parameter(&"shimmer_color", look.immune_color)
	_shimmer.set_shader_parameter(&"shimmer_speed", look.shimmer_speed)
	_shimmer.set_shader_parameter(&"shimmer_width", look.shimmer_width)


## Die Seelenernte: Ernte-Ansicht, Körper (beim Bodenkreis unsichtbar, immun schimmernd, erschöpft
## langsam), Kamerawackeln in den letzten Sekunden, Anker und ihre Blitze.
func _sync_harvest() -> void:
	var harvest := _state.get_harvest()
	var look := visual_config.harvest_look
	_harvest_view.show_harvest(harvest, _state.get_position(), _last_arena_size)
	var is_marker := harvest != null and harvest.get_state() == SoulHarvest.State.MARKER
	_body.visible = not is_marker
	_health_bar.visible = not is_marker
	_body.set_shimmer(_shimmer if _state.is_immune() else null)
	var is_exhausted := _state.get_stance() == SoulShepherdState.Stance.EXHAUSTED
	_body.set_speed_scale(look.exhausted_fps / visual_config.idle.fps if is_exhausted else 1.0)
	if _harvest_view.is_in_last_seconds():
		shake_requested.emit(look.last_seconds_shake_px, look.last_seconds_shake_ms)
	_sync_anchor_views(harvest)
	_sync_bolt_views(harvest)


## Die lebenden Anker als Ansichten aus dem Pool. Zerspringt einer, zeigt die Ernte-Ansicht seine
## Splitter und das verblassende Band, und die Kamera wackelt.
func _sync_anchor_views(harvest: SoulHarvest) -> void:
	var alive_ids: Dictionary[int, bool] = {}
	if harvest != null:
		for anchor in harvest.get_anchors():
			if anchor.is_destroyed:
				continue
			alive_ids[anchor.id] = true
			if not _anchor_views.has(anchor.id):
				_anchor_views[anchor.id] = _acquire_anchor_view()
			_anchor_views[anchor.id].show_anchor(
				anchor, _state.get_position(), harvest.get_ms_until_regen(anchor)
			)
		for anchor_id in harvest.consume_regenerated():
			if _anchor_views.has(anchor_id):
				_anchor_views[anchor_id].play_regen()
		harvest.consume_destroyed()
	var anchor_look := visual_config.anchor_look
	for anchor_id: int in _anchor_views.keys():
		if alive_ids.has(anchor_id):
			continue
		var view := _anchor_views[anchor_id]
		if harvest != null:
			AudioService.play(SoundEvent.Id.ANCHOR_DESTROYED)
			_harvest_view.shatter_anchor(view.position, view.get_band_points())
			shake_requested.emit(anchor_look.destroy_shake_px, anchor_look.destroy_shake_ms)
		view.release()
		_anchor_pool.append(view)
		_anchor_views.erase(anchor_id)


func _acquire_anchor_view() -> AnchorView:
	if not _anchor_pool.is_empty():
		return _anchor_pool.pop_back()
	var view := AnchorView.new()
	view.setup(
		visual_config.anchor_look,
		_soul_art,
		_band_material,
		gameplay_config.soul_harvest.anchor_hitbox_radius,
		health_bar_scene
	)
	_anchors.add_child(view)
	return view


## Die Seelenblitze aller Anker als Ansichten aus dem Pool, dazu Blitz beim Abschuss und Einschlag.
func _sync_bolt_views(harvest: SoulHarvest) -> void:
	var alive_keys: Dictionary[int, bool] = {}
	var bolt_config := gameplay_config.soul_harvest.anchor_bolt
	if harvest != null:
		for anchor in harvest.get_anchors():
			for orb in anchor.bolts.get_orbs():
				var key := anchor.id * BOLT_KEY_FACTOR + orb.id
				alive_keys[key] = true
				if not _bolt_views.has(key):
					_bolt_views[key] = _acquire_bolt_view()
				_bolt_views[key].show_orb(orb)
			for origin in anchor.bolts.consume_shot_origins():
				_play_spear_effect(origin).play_muzzle_flash(bolt_config, _bolt_art)
			for hit_position in anchor.bolts.consume_hit_positions():
				_play_spear_effect(hit_position).play_impact(bolt_config, _bolt_art)
	for key: int in _bolt_views.keys():
		if alive_keys.has(key):
			continue
		_bolt_views[key].release()
		_bolt_pool.append(_bolt_views[key])
		_bolt_views.erase(key)


func _acquire_bolt_view() -> ArcaneOrbView:
	if not _bolt_pool.is_empty():
		return _bolt_pool.pop_back()
	var view := spear_view_scene.instantiate() as ArcaneOrbView
	view.setup(gameplay_config.soul_harvest.anchor_bolt, _bolt_art)
	_bolts.add_child(view)
	return view


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.play_death()
	_harvest_view.show_harvest(null, _state.get_position(), _last_arena_size)
	_sync_anchor_views(null)
	_sync_bolt_views(null)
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
	_cage_view.clear()
	_bearer_layer.clear()
	_flood_view.hide_wall()
	_berserk_view.clear()
	_hunger_badge.visible = false
	_soulburn_badge.visible = false
	defeated.emit()
