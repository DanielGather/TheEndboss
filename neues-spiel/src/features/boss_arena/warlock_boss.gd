class_name WarlockBoss
extends BossCharacter
## Der Warlock als Szene (`WarlockBoss` in warlock.behavior.ts in TheIdle, der Teil, der
## Pixi-Objekte anlegt, bewegt und aufräumt, und `WarlockBossSprite`/`warlock.visuals.ts`): Sie
## besitzt den Domain-Zustand (`WarlockBossState`: Leben, Phase, Bewegung, Angriffe,
## Animationszustand), führt ihn jeden Frame weiter (`advance`) und hält ihre Ansichten nach: den
## Körper (`WarlockBody`), die Lebensleiste, die Feuerwand, das Strahlenkreuz, für jede Arkankugel
## eine Ansicht aus einem Pool und das Debug-Overlay. Die Wurzel sitzt im Ursprung der Arena, ihre
## Kinder haben Arena-Koordinaten.
##
## Die Szene führt nur aus: Alles, was entschieden wird (Takt, Ziele, Treffer, Zustand), entscheidet
## die Domain; sie meldet den Schaden an der Figur als Rückgabe von `advance` und den Tod als Signal
## (Regel 10: Call down, signal up). Die Ebenen von unten nach oben: Körper, Feuerwand,
## Strahlenkreuz, Arkankugeln und ihre Effekte, Lebensleiste, Debug-Overlay. Ist der Boss besiegt,
## spielt der Körper den Tod, was in der Luft ist verschwindet, und der Boss bewegt sich, greift an
## und trifft nicht mehr (in der Referenz endet der Kampf beim Sieg sofort).

## Die Wut beginnt (einmal je Kampf). Die Arena lässt daraufhin die Kamera wackeln. Beim Erscheinen
## der Feuerwand meldet er `shake_requested` (aus `BossCharacter`).
signal enraged(shake_px: float, shake_ms: float)

## Was die Debug-Tasten im Boss-Kampf auslösen (PRD Warlock-Mechaniken, Abschnitt 9).
enum DebugTrigger {
	## Eine Arkankugel jetzt.
	ORB,
	## Die Feuerwand jetzt.
	WALL,
	## Das Strahlenkreuz jetzt.
	BEAMS,
	## Die Wut jetzt.
	ENRAGE,
}

## Alle Spielzahlen: Leben, Phasen, Bewegung, Wut, Arkankugel, Feuerwand, Strahlenkreuz.
@export var gameplay_config: WarlockGameplayConfig
## Optik: Körper, Clips, Hitboxen, Lebensleiste, Debug-Farben.
@export var visual_config: WarlockVisualConfig
## Die Szene des Körpers (`WarlockBody`).
@export var body_scene: PackedScene
## Die Szene einer Arkankugel (`ArcaneOrbView`).
@export var orb_view_scene: PackedScene
## Die Szene eines kurzen Effekts der Arkankugel (`ArcaneOrbEffect`): Einschlag und Blitz.
@export var orb_effect_scene: PackedScene
## Die Texte seines Regeln-Fensters (Pausenmenü, Regel 12).
@export var info_ui: WarlockInfoUiConfig

var _state: WarlockBossState = null
var _body: WarlockBody = null
var _orb_art: ArcaneOrbArt = null
var _orb_views: Dictionary[int, ArcaneOrbView] = {}
var _orb_pool: Array[ArcaneOrbView] = []
var _is_debug_visible: bool = false
var _has_announced_defeat: bool = false
var _has_announced_enrage: bool = false
var _audio_cues: WarlockAudioCues = WarlockAudioCues.new()
var _last_player: CircleHitbox = null
var _last_arena_size: Vector2 = Vector2.ZERO

@onready var _orbs: Node2D = %Orbs
@onready var _sweep_wall_view: SweepWallView = %SweepWall
@onready var _sweep_wall_second_view: SweepWallView = %SweepWallSecond
@onready var _beams_view: RotatingBeamsView = %RotatingBeams
@onready var _orb_effects: Node2D = %OrbEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: WarlockDebugOverlay = %DebugOverlay


func _ready() -> void:
	rng.randomize()
	_orb_art = ArcaneOrbArt.build(gameplay_config.arcane_orb)
	# Der Körper bekommt die Config des Boss, bevor er bereit ist; er liegt ganz unten.
	_body = body_scene.instantiate() as WarlockBody
	_body.config = visual_config
	add_child(_body)
	move_child(_body, 0)
	_health_bar.setup(visual_config.health_bar)
	_debug_overlay.setup(visual_config, gameplay_config.arcane_orb.hitbox_radius_px)


## Beginnt den Kampf: Der Boss steht mit vollem Leben in Phase 1 auf dieser Position (Mitte des
## Körpers).
func begin(start_position: Vector2) -> void:
	_state = WarlockBossState.create(
		gameplay_config,
		visual_config,
		start_position,
		tier_modifiers.target_hp_multiplier,
		tier_modifiers.miss_heal_multiplier
	)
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
	_audio_cues.observe(_state.get_attacks())
	if _state.is_enraged() and not _has_announced_enrage:
		_announce_enrage()
	_sync_body_and_bar()
	_sync_sweep_wall_view(arena_size)
	_sync_rotating_beams_view(arena_size)
	_sync_orb_views()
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


## Der Faktor des Warlock-Zustands (Strahlenkreuz, Wut); der Warlock hat nur sich als Ziel.
func get_damage_taken_multiplier(_target_id: int) -> float:
	return 1.0 if _state == null else _state.get_damage_taken_multiplier()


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


## Das Regeln-Fenster mit seinen Angriffen, Phasen und der Wut, gebaut aus seiner Config.
func build_rules_info() -> DungeonInfoData:
	return WarlockInfoBuilder.build(gameplay_config, info_ui)


## Löst einen Angriff oder die Wut sofort aus (Debug-Tasten F7 bis F10, nur im Debug-Build): Die
## Angriffe ignorieren Abklingzeit und Phase, aber nicht die Sperre der großen Mechaniken (sie
## warten, bis sie dürfen); die Wut setzt das Leben auf ihre Schwelle.
func trigger_debug(trigger: DebugTrigger) -> void:
	if _state == null or _state.is_defeated():
		return
	match trigger:
		DebugTrigger.ORB:
			_state.get_attacks().orbs.request_cast()
		DebugTrigger.WALL:
			_state.get_attacks().wall.request_cast()
		DebugTrigger.BEAMS:
			_state.get_attacks().beams.request_cast()
		DebugTrigger.ENRAGE:
			_state.force_enrage()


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
	var opacity := _state.get_attacks().beams.get_boss_opacity()
	_body.modulate = Color(1.0, 1.0, 1.0, opacity)
	_health_bar.visible = opacity > 0.0
	_health_bar.position = _state.get_position()
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())


## Die Feuerwand: Die Ansicht folgt dem Zustand der Domain; beim Losfahren wackelt die Kamera.
func _sync_sweep_wall_view(arena_size: Vector2) -> void:
	_sync_one_wall(_sweep_wall_view, _state.get_attacks().wall, arena_size)
	_sync_one_wall(_sweep_wall_second_view, _state.get_attacks().wall_second, arena_size)


func _sync_one_wall(view: SweepWallView, wall: SweepWallAbility, arena_size: Vector2) -> void:
	if view.get_arena_size() != arena_size:
		view.setup(gameplay_config.sweep_wall, arena_size)
	view.show_wall(wall)
	if wall.consume_sweep_started():
		shake_requested.emit(
			gameplay_config.sweep_wall.screen_shake_px, gameplay_config.sweep_wall.screen_shake_ms
		)


## Das Strahlenkreuz: Die Ansicht folgt dem Zustand der Domain; der Körper blendet mit aus und ein.
func _sync_rotating_beams_view(arena_size: Vector2) -> void:
	var beams := _state.get_attacks().beams
	if _beams_view.get_arena_size() != arena_size:
		_beams_view.setup(gameplay_config.rotating_beams, arena_size)
	_beams_view.show_beams(beams, _state.get_position(), arena_size)


## Die Kugeln der Domain als Ansichten aus dem Pool, dazu Blitz beim Abschuss und Einschlag.
func _sync_orb_views() -> void:
	var orb_ability := _state.get_attacks().orbs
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


func _announce_enrage() -> void:
	_has_announced_enrage = true
	_audio_cues.play_enrage()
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
	_sweep_wall_second_view.hide_wall()
	_beams_view.hide_beams()
	defeated.emit()


func _release_all_orb_views() -> void:
	for orb_id: int in _orb_views.keys():
		_orb_views[orb_id].release()
		_orb_pool.append(_orb_views[orb_id])
	_orb_views.clear()
