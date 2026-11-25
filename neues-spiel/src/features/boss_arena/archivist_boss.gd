# gdlint: disable=max-public-methods
class_name ArchivistBoss
extends BossCharacter
## Der Archivar als Szene, der vierte Boss (PRD Boss4_Archivar): Sie führt den `ArchivistState`
## jeden Frame weiter und zeigt ihn mit Körper, Lebensleiste und Runengeschossen. Er heilt bei
## Fehlschüssen nicht und wehrt Treffer an der Phasengrenze und in den Zwischenphasen ab. Mit
## allen Funktionen der `BossCharacter`-Schnittstelle hat die Klasse mehr als 20 öffentliche
## Funktionen.

## Ein Debug-Sprung ist geschehen (nur im Debug-Build).
signal debug_jumped

## Was die Debug-Tasten im Kampf gegen ihn auslösen (PRD Abschnitt 13.1).
enum DebugTrigger {
	## Zum Anfang des nächsten gebauten Abschnitts.
	NEXT_SECTION,
	## Der laufende Abschnitt von vorn.
	RESTART_SECTION,
	## Zu einem bestimmten Abschnitt (Sprungliste).
	JUMP,
	## Die Lösung zeigen oder verbergen.
	TOGGLE_SOLUTION,
	## Eine Runenfolge beginnen.
	RUNES,
	## Ein Spiegelschild beginnen.
	MIRROR,
	## Ein Zeichen beginnen.
	SIGIL,
	## Ein Arena-Schlag (nur in Phase 2).
	STRIKE,
	## Das Labyrinth neu würfeln (nur in seiner Phase).
	MAZE,
	## Alle Laternen zünden (nur in Phase 3).
	LANTERNS,
	## Die Dunkelheit zeigen oder verbergen.
	DARKNESS,
}

## Alle Spielzahlen.
@export var gameplay_config: ArchivistGameplayConfig
## Optik: Körper, Clips, Lebensleiste, Debug-Farben.
@export var visual_config: ArchivistVisualConfig
## Texte.
@export var ui_config: ArchivistUiConfig
## Die Kacheln des Bodens.
@export var floor_tiles: ArenaFloorTilesConfig
## Die Szene eines Runengeschosses (`ArcaneOrbView`).
@export var bolt_view_scene: PackedScene
## Die Szene eines kurzen Effekts (`ArcaneOrbEffect`): Einschlag und Blitz.
@export var bolt_effect_scene: PackedScene

## Optik der Runenfolge.
@export var rune_visual_config: ArchivistRuneVisualConfig
## Optik des Spiegelschilds.
@export var mirror_visual_config: ArchivistMirrorVisualConfig
## Optik der Siegel.
@export var seal_visual_config: ArchivistSealVisualConfig
## Optik des Zeichens und der Kristalle.
@export var sigil_visual_config: ArchivistSigilVisualConfig
## Optik der zerbrechenden Arena.
@export var collapse_visual_config: ArchivistCollapseVisualConfig
## Optik von Korridor und Labyrinth.
@export var escape_visual_config: ArchivistEscapeVisualConfig
## Optik von Dunkelheit, Laternen und Wut-Warnung.
@export var darkness_visual_config: ArchivistDarknessVisualConfig

## Ist die Lösung eingeblendet (Debug-Taste C)?
var is_solution_visible: bool = false

var _state: ArchivistState = null
var _cues: ArchivistCues = null
var _profile: PlayerCombatProfile = PlayerCombatProfile.create(1.0, 1.0, 1.0, 1.0)
var _bolt_arts: Dictionary[ArchivistPhase.Phase, ArcaneOrbArt] = {}
## Je Phase die Ansichten ihrer Geschosse nach Nummer.
var _bolt_views: Dictionary[ArchivistPhase.Phase, Dictionary] = {}
## Wohin die Figur im nächsten Frame gesetzt wird; `Vector2.INF` = nirgends.
var _relocation: Vector2 = Vector2.INF
var _is_debug_visible: bool = false
var _has_announced_opening: bool = false
var _has_announced_enrage: bool = false
var _has_announced_defeat: bool = false
## Was von Runenfolge und Spiegelschild schon angesagt ist.
var _announced_runes: RuneSequence = null
var _has_announced_reverse: bool = false
var _announced_mirror_step: MirrorShield.Step = MirrorShield.Step.OFF
var _announced_seals: SealOrder = null
var _announced_sigil: SigilMemory = null
var _has_announced_crystals: bool = false
## Die Platten, deren Boden zu sehen ist, und die Zahl ihrer gezeigten Schläge.
var _shown_collapse: FloorCollapse = null
var _shown_strikes: int = 0
var _shown_phase: ArchivistPhase.Phase = ArchivistPhase.Phase.OPENING
var _has_announced_collapse: bool = false
## Text des Feuerballs, der gerade ein Siegel oder einen Kristall getroffen hat; leer bei
## automatischen Treffern.
var _object_hit_text: String = ""

@onready var _floor_view: ArenaFloorView = %FloorView
@onready var _collapse_view: FloorCollapseView = %CollapseView
@onready var _corridor_view: CorridorView = %CorridorView
@onready var _maze_view: MazeView = %MazeView
@onready var _darkness_view: DarknessView = %DarknessView
@onready var _rune_hint: RuneHintView = %RuneHint
@onready var _enrage_view: EnrageView = %EnrageView
@onready var _screen_fade: ScreenFade = %ScreenFade
@onready var _rune_view: RuneSequenceView = %RuneView
@onready var _seals_view: SealsView = %SealsView
@onready var _mirror_view: MirrorShieldView = %MirrorView
@onready var _sigil_view: SigilView = %SigilView
@onready var _body: ArchivistBody = %Body
@onready var _bolts: Node2D = %Bolts
@onready var _bolt_effects: Node2D = %BoltEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: ArchivistDebugOverlay = %DebugOverlay
@onready var _debug_line: Label = %DebugLine


func _ready() -> void:
	rng.randomize()
	_body.setup(visual_config)
	_rune_view.setup(rune_visual_config)
	_mirror_view.setup(mirror_visual_config)
	_seals_view.setup(seal_visual_config)
	_sigil_view.setup(sigil_visual_config)
	_collapse_view.setup(collapse_visual_config, gameplay_config.tile_size)
	_corridor_view.setup(escape_visual_config, floor_tiles, gameplay_config.tile_size)
	_maze_view.setup(escape_visual_config, floor_tiles, gameplay_config.maze.beam_radius)
	_darkness_view.setup(darkness_visual_config, gameplay_config.darkness)
	_enrage_view.setup(darkness_visual_config)
	_health_bar.setup(visual_config.health_bar)
	_debug_overlay.setup(visual_config)


func begin(start_position: Vector2) -> void:
	_state = ArchivistState.create(
		gameplay_config,
		visual_config,
		start_position,
		_profile,
		tier_modifiers.target_hp_multiplier
	)
	_state.rng = rng
	_cues = ArchivistCues.create(ui_config.rune_pitch_step)
	for phase in _state.get_bolts():
		_bolt_arts[phase] = ArcaneOrbArt.build(gameplay_config.bolt.get_for_phase(phase))
		_bolt_views[phase] = {}
	_sync_floor(0.0)
	_sync_body_and_bar()


func set_player_profile(profile: PlayerCombatProfile) -> void:
	_profile = profile


func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	var damage_to_player := _state.advance(delta_ms, player, arena_size)
	_sync_body_and_bar()
	_sync_bolt_views()
	_sync_mechanic_views(delta_ms, player.center, arena_size)
	_sync_floor(delta_ms)
	_sync_sigil(delta_ms, arena_size)
	_sync_escape(delta_ms)
	_sync_darkness(delta_ms, player.center, arena_size)
	_sync_enrage()
	_announce()
	_cues.observe(_state, gameplay_config.timeline.enrage_at_s - _state.get_fight_ms() / 1000.0)
	if _is_debug_visible:
		_show_debug()
	return damage_to_player


## Schaden am Boss. Bei 0 Leben ist er besiegt und meldet es einmal.
func take_damage(amount: float) -> void:
	if _state == null:
		return
	_state.take_damage(amount)
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())
	if _state.is_defeated() and not _has_announced_defeat:
		_announce_defeat()


## Der Archivar heilt bei Fehlschüssen nicht.
func heal_on_player_miss(_miss_count: int) -> void:
	pass


func heals_on_player_miss() -> bool:
	return false


## Der Boss, die Siegel (diese erst nach dem Zeigen), die Kristalle und die zündbaren Laternen.
func get_targets() -> Array[CombatTarget]:
	var targets := super.get_targets()
	if _state != null:
		targets.append_array(_state.get_object_targets())
	return targets


## In den Zwischenphasen heilt die Figur nicht.
func get_player_healing_multiplier() -> float:
	return _state.get_player_healing_multiplier() if _state != null else 1.0


## In den Zwischenphasen „Immun“, an der Phasengrenze „Geschützt“; an Siegeln, Kristallen und
## Laternen der Stand.
func deflect_hit(target_id: int, _hit_position: Vector2) -> String:
	if _state == null:
		return ""
	if target_id != BOSS_TARGET_ID:
		var object_text := _object_hit_text if _object_hit_text != "" else ui_config.immune_text
		_object_hit_text = ""
		return object_text
	if _state.is_immune():
		return ui_config.immune_text
	if _state.get_mirror().is_active():
		return ui_config.mirror_text
	return ui_config.protected_text if _state.is_protected() else ""


## Während einer Runenfolge keine.
func get_contact_hitboxes() -> Array[CircleHitbox]:
	if _state == null or not _state.has_contact_damage():
		return []
	return super.get_contact_hitboxes()


## Im Spiegelschild wirft er den Feuerball zurück; an Siegeln und Kristallen zählt
## der Treffer.
func register_fireball_hit(target_id: int) -> void:
	if _state == null:
		return
	if target_id == BOSS_TARGET_ID:
		_state.reflect_fireball()
		return
	if target_id >= ArchivistState.FIRST_LANTERN_ID:
		_object_hit_text = ""
		if _state.light_lantern(target_id - ArchivistState.FIRST_LANTERN_ID):
			_object_hit_text = ui_config.lantern_text
			AudioService.play(SoundEvent.Id.ARCHIVIST_LANTERN_LIT)
		return
	if target_id >= ArchivistState.FIRST_CRYSTAL_ID:
		_hit_crystal(target_id - ArchivistState.FIRST_CRYSTAL_ID)
		return
	_hit_seal(target_id - ArchivistState.FIRST_SEAL_ID)


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


func get_hp_fraction() -> float:
	return _state.get_hp() / _state.get_max_hp()


func get_max_hp() -> float:
	return _state.get_max_hp()


func get_floor() -> ArenaFloor:
	return _state.get_player_floor() if _state != null else null


func get_play_rect(arena_size: Vector2) -> Rect2:
	return _state.get_play_rect() if _state != null else super.get_play_rect(arena_size)


func get_camera_rect(arena_size: Vector2) -> Rect2:
	return _state.get_camera_rect() if _state != null else super.get_camera_rect(arena_size)


## Im Labyrinth ist er nicht da.
func is_targetable() -> bool:
	return _state == null or _state.is_present()


func pull_mechanic_hits() -> Array[MechanicHit]:
	return _state.pull_mechanic_hits() if _state != null else [] as Array[MechanicHit]


## Setzt die Figur im nächsten Frame an diesen Ort.
func request_player_relocation(target: Vector2) -> void:
	_relocation = target


func pull_player_relocation() -> Vector2:
	var target := _relocation
	_relocation = Vector2.INF
	# Auch der Sturz wird abgeholt; der Sprung geht vor.
	var fall_target := _state.pull_player_target() if _state != null else Vector2.INF
	if fall_target.is_finite() and _state.get_phase() == ArchivistPhase.Phase.DECAY:
		AudioService.play(SoundEvent.Id.ARCHIVIST_FALL)
	return target if target.is_finite() else fall_target


func find_feasibility_problems(baseline: PlayerBaseline) -> Array[String]:
	return ArchivistFeasibility.find_problems(gameplay_config, baseline)


func build_rules_info() -> DungeonInfoData:
	return ArchivistInfoBuilder.build(gameplay_config, ui_config)


## Der Domain-Zustand (nur lesen).
func get_state() -> ArchivistState:
	return _state


func get_body() -> ArchivistBody:
	return _body


## Löst eine Debug-Taste aus. `true`, wenn gesprungen wurde (die Arena stellt dann die Figur
## zurück). Noch nicht gebaute Abschnitte sind kein Ziel.
func trigger_debug(trigger: DebugTrigger, section: ArchivistSection.Section) -> bool:
	if _state == null or _state.is_defeated():
		return false
	var target := section
	match trigger:
		DebugTrigger.NEXT_SECTION:
			target = ArchivistSection.get_next(_state.get_section())
		DebugTrigger.RESTART_SECTION:
			target = _state.get_section()
		DebugTrigger.JUMP:
			target = section
		_:
			_trigger_mechanic(trigger)
			return false
	_jump_to(target)
	return true


func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	_debug_overlay.visible = should_show
	if should_show and _state != null:
		_show_debug()


## Die Debug-Tasten, die nicht springen.
func _trigger_mechanic(trigger: DebugTrigger) -> void:
	match trigger:
		DebugTrigger.TOGGLE_SOLUTION:
			is_solution_visible = not is_solution_visible
		DebugTrigger.RUNES:
			_state.start_runes()
		DebugTrigger.MIRROR:
			_state.start_mirror()
		DebugTrigger.SIGIL:
			_state.start_sigil()
		DebugTrigger.STRIKE:
			_state.start_strike()
		DebugTrigger.MAZE:
			_state.reroll_maze()
		DebugTrigger.LANTERNS:
			_state.light_all_lanterns()
		DebugTrigger.DARKNESS:
			_darkness_view.is_darkness_enabled = not _darkness_view.is_darkness_enabled


func _jump_to(section: ArchivistSection.Section) -> void:
	_state.jump_to(section)
	_has_announced_opening = true
	_has_announced_enrage = false
	_relocation = Vector2.INF
	_shown_phase = _state.get_phase()
	_screen_fade.stop()
	_darkness_view.clear()
	_sync_escape(0.0)
	_sync_enrage()
	_sync_floor(0.0)
	_sync_body_and_bar()
	_sync_bolt_views()
	debug_jumped.emit()
	announced.emit(
		ui_config.debug_jump_format.format({"section": ui_config.get_section_name(section)})
	)


## Die Ansagen zum Kampfbeginn und vor der Wut. Nach einem Sprung zum Wut-Test steht die Ansage
## des Sprungs noch; die der Wut kommt darüber.
func _announce() -> void:
	if not _has_announced_opening:
		_has_announced_opening = true
		announced.emit(ui_config.opening_announcement)
	if not _has_announced_enrage and _state.is_enrage_near():
		_has_announced_enrage = true
		announced.emit(ui_config.enrage_announcement)
	_announce_runes()
	var mirror_step := _state.get_mirror().get_step()
	if mirror_step != _announced_mirror_step and mirror_step == MirrorShield.Step.ANNOUNCE:
		announced.emit(ui_config.mirror_announcement)
	_announced_mirror_step = mirror_step
	if _state.get_seals() != _announced_seals:
		_announced_seals = _state.get_seals()
		if _announced_seals != null:
			announced.emit(ui_config.seal_announcement)
	_announce_sigil()
	if _state.has_cracked_all() and not _has_announced_collapse:
		announced.emit(ui_config.escape_announcement)
	_has_announced_collapse = _state.has_cracked_all()


func _announce_sigil() -> void:
	var sigil := _state.get_sigil()
	if sigil != _announced_sigil:
		_announced_sigil = sigil
		_has_announced_crystals = false
		if sigil != null:
			announced.emit(ui_config.sigil_announcement)
	if sigil == null or _has_announced_crystals:
		return
	if sigil.get_step() == SigilMemory.Step.CRYSTALS:
		_has_announced_crystals = true
		announced.emit(ui_config.crystal_announcement)


## Die Ansage einer neuen Folge; beginnt sie zu leuchten und gilt sie rückwärts, auch das.
func _announce_runes() -> void:
	var runes := _state.get_runes()
	if runes != _announced_runes:
		_announced_runes = runes
		_has_announced_reverse = false
		if runes != null:
			announced.emit(ui_config.rune_announcement)
	if runes == null or not runes.is_reversed() or _has_announced_reverse:
		return
	if runes.get_step() == RuneSequence.Step.SHOW:
		_has_announced_reverse = true
		announced.emit(ui_config.reverse_announcement)


func _sync_mechanic_views(delta_ms: float, player_center: Vector2, arena_size: Vector2) -> void:
	var has_wave := _rune_view.show_runes(
		_state.get_runes(),
		arena_size,
		delta_ms,
		ui_config.reverse_announcement,
		is_solution_visible
	)
	_body.modulate.a = (
		rune_visual_config.boss_alpha_while_showing if _state.is_showing_runes() else 1.0
	)
	if has_wave:
		AudioService.play(SoundEvent.Id.ARCHIVIST_RUNE_WAVE)
		shake_requested.emit(rune_visual_config.shake_px, rune_visual_config.shake_ms)
	_seals_view.show_seals(
		_state.get_seals(),
		delta_ms,
		_state.get_position(),
		_state.get_phase_remaining_ms(),
		is_solution_visible
	)
	var has_reflected := _state.consume_reflections() > 0
	if has_reflected:
		AudioService.play(SoundEvent.Id.ARCHIVIST_MIRROR_REFLECT)
	_mirror_view.show_mirror(
		_state.get_mirror(), _state.get_position(), player_center, delta_ms, has_reflected
	)


## Der Boden und seine Platten; ein neuer Schlag wackelt und staubt.
func _sync_floor(delta_ms: float) -> void:
	var collapse := _state.get_collapse()
	# Nach einem Phasenwechsel oder Sprung sind es neue Platten.
	var is_new := collapse != _shown_collapse
	if is_new or _state.get_strike_count() < _shown_strikes:
		_shown_collapse = collapse
		_shown_strikes = 0
	if collapse.consume_floor_change() or is_new:
		_floor_view.show_floor(_state.get_floor(), floor_tiles)
	_collapse_view.show_collapse(collapse, delta_ms)
	if _state.get_strike_count() == _shown_strikes:
		return
	_shown_strikes = _state.get_strike_count()
	_collapse_view.play_strike(_state.get_position())
	AudioService.play(SoundEvent.Id.ARCHIVIST_PLATE_CRACK)
	shake_requested.emit(collapse_visual_config.shake_px, collapse_visual_config.shake_ms)
	announced.emit(ui_config.strike_announcement)


func _sync_sigil(delta_ms: float, arena_size: Vector2) -> void:
	var has_collapsed := _sigil_view.show_sigil(
		_state.get_sigil(), _get_sign_position(), arena_size, delta_ms, is_solution_visible
	)
	if has_collapsed:
		AudioService.play(SoundEvent.Id.ARCHIVIST_SIGIL_COLLAPSE)
		shake_requested.emit(sigil_visual_config.shake_px, sigil_visual_config.shake_ms)


## Korridor und Labyrinth; beim Wechsel dorthin wird es kurz schwarz, am Ausgang hell.
func _sync_escape(delta_ms: float) -> void:
	_corridor_view.show_corridor(_state.get_corridor(), delta_ms)
	_maze_view.show_maze(
		_state.get_maze(), _state.get_phase_remaining_ms(), delta_ms, is_solution_visible
	)
	_body.visible = _state.is_present()
	_health_bar.visible = _state.is_present()
	if _state.has_cracked_all() and not _has_announced_collapse:
		shake_requested.emit(escape_visual_config.shake_px, escape_visual_config.shake_ms)
	if _state.get_phase() != _shown_phase:
		_shown_phase = _state.get_phase()
		_play_area_change()
	_screen_fade.advance(delta_ms, _state.get_camera_rect())


func _play_area_change() -> void:
	var duration_ms := gameplay_config.corridor.blackout_s * 1000.0
	match _shown_phase:
		ArchivistPhase.Phase.ESCAPE_CORRIDOR:
			_screen_fade.play(escape_visual_config.blackout_color, duration_ms)
			announced.emit(ui_config.corridor_announcement)
		ArchivistPhase.Phase.ESCAPE_MAZE:
			_screen_fade.play(escape_visual_config.blackout_color, duration_ms)
			announced.emit(ui_config.maze_announcement)
		ArchivistPhase.Phase.DARKNESS:
			_screen_fade.play(escape_visual_config.flash_color, duration_ms)
			announced.emit(ui_config.darkness_announcement)


## Lichtkreise, Laternen und das Schimmern des leuchtenden Runenfelds.
func _sync_darkness(delta_ms: float, player_center: Vector2, arena_size: Vector2) -> void:
	var lights := _state.get_lights()
	var circles := PackedVector3Array()
	if lights != null:
		var sigil := _state.get_sigil()
		var is_shown := sigil != null and sigil.get_step() == SigilMemory.Step.SHOW
		circles = lights.get_circles(
			player_center, _state.get_position(), _get_sign_position() if is_shown else Vector2.INF
		)
	var runes := _state.get_runes()
	var lit_rune := Rect2()
	if runes != null and runes.get_step() == RuneSequence.Step.SHOW and runes.get_lit_field() >= 0:
		lit_rune = runes.get_field_rect(runes.get_lit_field())
	_darkness_view.show_lights(lights, circles, lit_rune, arena_size, delta_ms, is_solution_visible)
	_rune_hint.show_hint(
		_darkness_view.get_hint_rect(),
		Color(darkness_visual_config.rune_hint_color, gameplay_config.darkness.rune_hint_alpha)
	)


func _sync_enrage() -> void:
	var timeline := gameplay_config.timeline
	var remaining_ms := timeline.enrage_at_s * 1000.0 - _state.get_fight_ms()
	var share := clampf(1.0 - remaining_ms / (timeline.enrage_warning_s * 1000.0), 0.0, 1.0)
	_enrage_view.show_countdown(
		_state.is_enrage_near(), remaining_ms, share, _state.get_camera_rect()
	)


## Das Zeichen schwebt über seinem Kopf.
func _get_sign_position() -> Vector2:
	var sign_offset := visual_config.sigil_px * visual_config.scale
	if not _state.get_animation().facing_right:
		sign_offset.x = -sign_offset.x
	return _state.get_position() + sign_offset


func _hit_crystal(crystal: int) -> void:
	var sigil := _state.get_sigil()
	match _state.hit_crystal(crystal):
		SigilMemory.HitResult.HIT:
			_sigil_view.play_hit(crystal)
			_object_hit_text = ui_config.seal_progress_format.format(
				{"hits": sigil.get_hits(crystal), "needed": gameplay_config.sigil.hits}
			)
		SigilMemory.HitResult.SOLVED:
			_object_hit_text = ui_config.crystal_right_text
			AudioService.play(SoundEvent.Id.ARCHIVIST_CRYSTAL_BROKEN)
		SigilMemory.HitResult.WRONG:
			_object_hit_text = ui_config.crystal_wrong_text


func _hit_seal(seal: int) -> void:
	var hit_result := _state.hit_seal(seal)
	_seals_view.play_hit(seal, hit_result)
	match hit_result:
		SealOrder.HitResult.HIT:
			AudioService.play(SoundEvent.Id.ARCHIVIST_SEAL_HIT)
			_object_hit_text = ui_config.seal_progress_format.format(
				{"hits": _state.get_seals().get_hits(), "needed": gameplay_config.seals.hits}
			)
		SealOrder.HitResult.BROKEN:
			_object_hit_text = ui_config.seal_broken_text
			AudioService.play(SoundEvent.Id.ARCHIVIST_SEAL_BROKEN)
		SealOrder.HitResult.BACKLASH:
			_object_hit_text = ui_config.seal_wrong_text
			shake_requested.emit(seal_visual_config.shake_px, seal_visual_config.shake_ms)


func _show_debug() -> void:
	_debug_overlay.show_hitbox(_state.get_hitbox())
	_debug_line.text = ArchivistDebugLine.build(_state, ui_config)


func _sync_body_and_bar() -> void:
	var animation := _state.get_animation()
	_body.position = _state.get_position()
	_body.show_state(animation.state, animation.facing_right, animation.consume_restart())
	_health_bar.position = _state.get_position()
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())


## Die Geschosse jeder Phase als Ansichten, dazu Blitz beim Abschuss und Einschlag.
func _sync_bolt_views() -> void:
	var bolts := _state.get_bolts()
	for phase in bolts:
		var views := _bolt_views[phase]
		var alive_ids: Dictionary[int, bool] = {}
		for orb in bolts[phase].get_orbs():
			alive_ids[orb.id] = true
			if not views.has(orb.id):
				views[orb.id] = _add_bolt_view(phase)
			(views[orb.id] as ArcaneOrbView).show_orb(orb)
		for orb_id: int in views.keys():
			if not alive_ids.has(orb_id):
				_remove_bolt_view(views, orb_id)
		var bolt_config := gameplay_config.bolt.get_for_phase(phase)
		for origin in bolts[phase].consume_shot_origins():
			_add_effect(origin).play_muzzle_flash(bolt_config, _bolt_arts[phase])
		for hit_position in bolts[phase].consume_hit_positions():
			_add_effect(hit_position).play_impact(bolt_config, _bolt_arts[phase])


func _add_bolt_view(phase: ArchivistPhase.Phase) -> ArcaneOrbView:
	var view := bolt_view_scene.instantiate() as ArcaneOrbView
	view.setup(gameplay_config.bolt.get_for_phase(phase), _bolt_arts[phase])
	_bolts.add_child(view)
	return view


func _remove_bolt_view(views: Dictionary, orb_id: int) -> void:
	var view := views[orb_id] as ArcaneOrbView
	views.erase(orb_id)
	_bolts.remove_child(view)
	view.queue_free()


func _add_effect(effect_position: Vector2) -> ArcaneOrbEffect:
	var effect := bolt_effect_scene.instantiate() as ArcaneOrbEffect
	effect.position = effect_position
	_bolt_effects.add_child(effect)
	return effect


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.play_death()
	for phase in _bolt_views:
		for orb_id: int in _bolt_views[phase].keys():
			_remove_bolt_view(_bolt_views[phase], orb_id)
	_rune_view.show_runes(null, Vector2.ZERO, 0.0, "", false)
	_mirror_view.visible = false
	_seals_view.clear()
	_sigil_view.clear()
	_collapse_view.clear()
	_darkness_view.clear()
	_enrage_view.visible = false
	_body.modulate.a = 1.0
	defeated.emit()
