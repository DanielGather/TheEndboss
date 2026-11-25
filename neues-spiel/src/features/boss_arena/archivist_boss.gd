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

## Ist die Lösung eingeblendet (Debug-Taste C)? Die Mechaniken ab Etappe 3 lesen es.
var is_solution_visible: bool = false

var _state: ArchivistState = null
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

@onready var _floor_view: ArenaFloorView = %FloorView
@onready var _body: ArchivistBody = %Body
@onready var _bolts: Node2D = %Bolts
@onready var _bolt_effects: Node2D = %BoltEffects
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _debug_overlay: ArchivistDebugOverlay = %DebugOverlay
@onready var _debug_line: Label = %DebugLine


func _ready() -> void:
	rng.randomize()
	_body.setup(visual_config)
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
	for phase in _state.get_bolts():
		_bolt_arts[phase] = ArcaneOrbArt.build(gameplay_config.bolt.get_for_phase(phase))
		_bolt_views[phase] = {}
	_floor_view.show_floor(_state.get_floor(), floor_tiles)
	_sync_body_and_bar()


func set_player_profile(profile: PlayerCombatProfile) -> void:
	_profile = profile


func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	var damage_to_player := _state.advance(delta_ms, player, arena_size)
	_sync_body_and_bar()
	_sync_bolt_views()
	_announce()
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


## In den Zwischenphasen „Immun“, an der Phasengrenze „Geschützt“.
func deflect_hit(_target_id: int, _hit_position: Vector2) -> String:
	if _state == null:
		return ""
	if _state.is_immune():
		return ui_config.immune_text
	return ui_config.protected_text if _state.is_protected() else ""


func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


func get_hp_fraction() -> float:
	return _state.get_hp() / _state.get_max_hp()


func get_max_hp() -> float:
	return _state.get_max_hp()


func get_floor() -> ArenaFloor:
	return _state.get_floor() if _state != null else null


func pull_mechanic_hits() -> Array[MechanicHit]:
	return _state.pull_mechanic_hits() if _state != null else [] as Array[MechanicHit]


## Setzt die Figur im nächsten Frame an diesen Ort.
func request_player_relocation(target: Vector2) -> void:
	_relocation = target


func pull_player_relocation() -> Vector2:
	var target := _relocation
	_relocation = Vector2.INF
	return target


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
		DebugTrigger.TOGGLE_SOLUTION:
			is_solution_visible = not is_solution_visible
			return false
		DebugTrigger.NEXT_SECTION:
			target = ArchivistSection.get_next_built(_state.get_section())
		DebugTrigger.RESTART_SECTION:
			target = _state.get_section()
	if trigger == DebugTrigger.JUMP and not ArchivistSection.is_built(target):
		return false
	_jump_to(target)
	return true


func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	_debug_overlay.visible = should_show
	if should_show and _state != null:
		_show_debug()


func _jump_to(section: ArchivistSection.Section) -> void:
	_state.jump_to(section)
	_has_announced_opening = true
	_has_announced_enrage = false
	_relocation = Vector2.INF
	_floor_view.show_floor(_state.get_floor(), floor_tiles)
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
	defeated.emit()
