# gdlint: disable=max-public-methods
class_name ArchivistState
extends RefCounted
## Der Archivar als Entscheidung (PRD Boss4_Archivar): Leben mit Phasengrenzen, Phasen nach Zeit,
## Wut, Bewegung, Runengeschoss, Runenfolge, Spiegelschild, Siegel, Zeichen, zerbrechende Arena,
## Korridor, Labyrinth, Dunkelheit und der Debug-Sprung. Die Szene (`ArchivistBoss`) zeigt ihn.
## Alle Zeiten sind Boss-Zeit (mit „Hastig“ läuft sie schneller).

## Nummer des ersten Siegels und des ersten Kristalls unter den Zielen (0 ist der Boss).
const FIRST_SEAL_ID: int = 1
const FIRST_CRYSTAL_ID: int = 101
## Nummer der ersten Laterne.
const FIRST_LANTERN_ID: int = 201

## Entscheidet je Mechanik, ob ihr Treffer die Figur erreicht (nur die Balancing-Simulation setzt
## einen; `null` = jeder Treffer zählt).
var hit_filter: PlayerHitFilter = null
## Die Zufallsquelle der Mechaniken (Regel 5); wer den Kampf führt, setzt sie.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Gibt es Abgrund, Korridor und Labyrinth? Die Simulation kennt sie nicht und schaltet sie ab.
var has_terrain: bool = true

var _gameplay: ArchivistGameplayConfig
var _visual: ArchivistVisualConfig
var _max_hp: float
var _hp: float
var _start_position: Vector2
var _mover: BossMoverState
var _phase: ArchivistPhase.Phase = ArchivistPhase.Phase.OPENING
var _fight_ms: float = 0.0
var _phase_ms: float = 0.0
var _animation: ArchivistAnimation = ArchivistAnimation.new()
## Die Fächer mit skaliertem Schaden je Phase und ihre Fähigkeiten.
var _bolt_configs: Dictionary[ArchivistPhase.Phase, WarlockArcaneOrbConfig] = {}
var _bolts: Dictionary[ArchivistPhase.Phase, ArcaneOrbAbility] = {}
var _floor: ArenaFloor
var _mechanic_hits: Array[MechanicHit] = []
## Die laufende Runenfolge (`null` = keine) und ihr Takt (`null` = keine in dieser Phase).
var _runes: RuneSequence = null
var _rune_timer: MechanicTimer = null
## Ist in dieser Phase schon eine Runenfolge zu Ende gegangen?
var _has_finished_runes: bool = false
var _mirror: MirrorShield
var _mirror_timer: MechanicTimer = null
var _new_reflections: int = 0
## Die Siegel (`null` = nicht ihre Phase).
var _seals: SealOrder = null
var _windows: MechanicWindows
## Ist eine Runenfolge, ein Zeichen, ein Schlag fällig und wartet auf ihr Fenster?
var _is_rune_due: bool = false
var _is_sigil_due: bool = false
var _is_strike_due: bool = false
var _sigil: SigilMemory = null
var _sigil_timer: MechanicTimer = null
var _collapse: FloorCollapse
var _strike_timer: MechanicTimer = null
var _strike_count: int = 0
var _player_center: Vector2 = Vector2.ZERO
## Der Korridor und das Labyrinth (`null` = nicht ihre Phase).
var _corridor: EscapeCorridor = null
var _maze: MazeRun = null
var _has_cracked_all: bool = false
## Laternen und Lichtkreise (`null` = nicht Phase 3).
var _lights: DarknessLights = null
## Wohin die Figur gesetzt wird; `Vector2.INF` = nirgends.
var _player_target: Vector2 = Vector2.INF


## Ein neuer Boss mit vollem Leben in Phase 1. `profile` ist die Figur beim Kampfstart; danach
## stehen Leben und Schaden fest.
static func create(
	gameplay: ArchivistGameplayConfig,
	visual: ArchivistVisualConfig,
	start_position: Vector2,
	profile: PlayerCombatProfile,
	target_hp_multiplier: float = 1.0
) -> ArchivistState:
	var boss := ArchivistState.new()
	var life := gameplay.life
	boss._gameplay = gameplay
	boss._visual = visual
	boss._start_position = start_position
	boss._mover = BossMoverState.create_at(start_position)
	boss._max_hp = (
		EncounterScaling.scale_target_hp(life.max_hp, profile, life.hp_scaling_share)
		* target_hp_multiplier
	)
	boss._hp = boss._max_hp
	for phase: ArchivistPhase.Phase in ArchivistPhase.Phase.values():
		var base := gameplay.bolt.get_for_phase(phase)
		if base == null:
			continue
		var scaled := base.duplicate() as WarlockArcaneOrbConfig
		scaled.damage = EncounterScaling.scale_damage(
			base.damage, profile, life.damage_scaling_share
		)
		boss._bolt_configs[phase] = scaled
	boss._reset_bolts()
	boss._floor = ArenaFloor.create(Vector2.ZERO, gameplay.arena_tiles, gameplay.tile_size)
	boss._mirror = MirrorShield.create(gameplay.mirror_shield)
	boss._reset_mechanics()
	return boss


## Ein Frame des Bosses: Zeit und Phase, Wut, Bewegung, Animation, Runengeschoss. Gibt den Schaden
## an der Figur zurück.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if is_defeated():
		return 0.0
	_fight_ms += delta_ms
	_phase_ms += delta_ms
	_player_center = player.center
	_advance_phase()
	_advance_mechanics(delta_ms, player.center)
	_advance_floor(delta_ms)
	_advance_escape(delta_ms, player)
	# Bei den Siegeln schwebt er in der Mitte, eine Runenfolge räumt er und wartet neben ihr.
	if _corridor != null:
		_mover = BossMoverState.create_at(_corridor.get_boss_position())
	elif _seals != null:
		_mover = ArchivistMover.move_to(_mover, delta_ms, arena_size / 2.0, _gameplay.movement)
	elif _runes != null:
		_mover = ArchivistMover.leave_grid(_mover, delta_ms, _runes.get_grid(), _gameplay.movement)
	elif is_showing_sigil():
		_mover = BossMoverState.create_at(_mover.position)
	else:
		_mover = ArchivistMover.tick(
			_mover, delta_ms, player.center, arena_size, _gameplay.movement
		)
	_animation.held_state = _get_held_state()
	_animation.advance(
		delta_ms,
		_mover.velocity.length() > _visual.stationary_speed_threshold,
		_visual.get_attack_duration_ms(),
		_visual.get_hurt_duration_ms()
	)
	var damage := PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.ARCHIVIST_BOLT, _advance_bolts(delta_ms, player, arena_size)
	)
	_animation.resolve_facing(_mover.position, player.center, _mover.velocity.x)
	if is_enraged():
		_add_hit(MechanicHit.damage_check())
	return damage


## Die Treffer mit Prozent-Schaden oder tödlich seit dem letzten Abholen.
func pull_mechanic_hits() -> Array[MechanicHit]:
	var hits := _mechanic_hits
	_mechanic_hits = []
	return hits


## Schaden am Boss: In den Zwischenphasen und an der Phasengrenze keiner; das Leben sinkt höchstens
## bis zur Grenze der Phase.
func take_damage(amount: float) -> void:
	if is_defeated() or is_immune() or is_protected() or _mirror.is_active():
		return
	_hp = maxf(get_floor_hp(), _hp - amount)
	_animation.trigger_hurt(_visual.hurt_cooldown_ms)


## Ein Feuerball hat den Boss getroffen: Im Spiegelschild wirft er ihn auf die Figur zurück.
func reflect_fireball() -> void:
	if not _mirror.is_active():
		return
	_new_reflections += 1
	_add_hit(
		MechanicHit.percent(
			CombatMechanic.Kind.MIRROR_REFLECT, _gameplay.mirror_shield.reflect_hp_share, true
		)
	)


## Wie viele Feuerbälle er seit dem letzten Aufruf zurückgeworfen hat.
func consume_reflections() -> int:
	var count := _new_reflections
	_new_reflections = 0
	return count


## Beginnt eine Runenfolge (auch eine laufende neu); in den Zwischenphasen nicht.
func start_runes() -> void:
	var phase_index := _get_main_phase_index()
	if phase_index < 0 or is_defeated():
		return
	var config := _gameplay.rune_sequence
	_runes = RuneSequence.create(config.phases[phase_index], config, _floor, rng)
	if _runes != null:
		var window := _get_rune_window()
		_windows.reserve(window.x, window.y)


## Beginnt ein Zeichen (auch ein laufendes neu); in den Zwischenphasen nicht.
func start_sigil() -> void:
	if _get_main_phase_index() < 0 or is_defeated():
		return
	_sigil = SigilMemory.create(_gameplay.sigil, rng)
	_windows.reserve(
		_phase_ms + _sigil.get_window_start_ms(), _phase_ms + _sigil.get_window_end_ms()
	)


## Ein Arena-Schlag; nur in Phase 2.
func start_strike() -> void:
	if _phase != ArchivistPhase.Phase.DECAY or is_defeated() or not has_terrain:
		return
	var kept: Array[Vector2] = []
	if _sigil != null:
		for crystal in _sigil.get_crystal_count():
			kept.append(_sigil.get_crystal_center(crystal))
	if _runes != null:
		for field in _runes.get_field_count():
			kept.append(_runes.get_field_rect(field).get_center())
	var collapse := _gameplay.floor_collapse
	_collapse.strike(_player_center, kept, _phase_ms >= collapse.rebuild_from_s * 1000.0, rng)
	_windows.reserve(_phase_ms, _phase_ms + collapse.warning_s * 1000.0)
	_animation.trigger_attack()
	_strike_count += 1


## Ein Feuerball hat diesen Kristall getroffen. Ein zerstörter falscher ist tödlich.
func hit_crystal(crystal: int) -> SigilMemory.HitResult:
	if _sigil == null:
		return SigilMemory.HitResult.IGNORED
	var hit_result := _sigil.register_hit(crystal)
	if hit_result == SigilMemory.HitResult.WRONG:
		_add_hit(MechanicHit.lethal(CombatMechanic.Kind.SIGIL_COLLAPSE))
	return hit_result


## Das laufende Zeichen (nur lesen; Treffer über `hit_crystal`), `null` = keines.
func get_sigil() -> SigilMemory:
	return _sigil


func get_sigil_timer() -> MechanicTimer:
	return _sigil_timer


## Die Platten der Arena (nur lesen).
func get_collapse() -> FloorCollapse:
	return _collapse


func get_strike_timer() -> MechanicTimer:
	return _strike_timer


## Wie viele Arena-Schläge es in dieser Phase gab.
func get_strike_count() -> int:
	return _strike_count


## Wohin die Figur gesetzt wird (Sturz, Korridor, Labyrinth), nur einmal; `Vector2.INF` = nirgends.
func pull_player_target() -> Vector2:
	var target := _player_target
	_player_target = Vector2.INF
	return target


## Siegel und Kristalle, die gerade getroffen werden können.
func get_object_targets() -> Array[CombatTarget]:
	if _seals != null:
		return _seals.get_targets(FIRST_SEAL_ID)
	var targets: Array[CombatTarget] = []
	if _sigil != null:
		targets.append_array(_sigil.get_targets(FIRST_CRYSTAL_ID))
	if _lights != null:
		targets.append_array(_lights.get_targets(FIRST_LANTERN_ID))
	return targets


## Ein Feuerball hat diese Laterne getroffen. `true`, wenn er sie gezündet hat.
func light_lantern(lantern: int) -> bool:
	return _lights != null and _lights.light(lantern)


## Alle Laternen brennen (Debug); nur in Phase 3.
func light_all_lanterns() -> void:
	if _lights != null:
		_lights.light_all()


## Laternen und Lichtkreise (nur lesen; Treffer über `light_lantern`), `null` = nicht Phase 3.
func get_lights() -> DarknessLights:
	return _lights


## Zeigt er gerade ein Zeichen (samt Ansage)?
func is_showing_sigil() -> bool:
	return _sigil != null and _sigil.get_step() <= SigilMemory.Step.SHOW


## Beginnt ein Spiegelschild; in den Zwischenphasen nicht.
func start_mirror() -> void:
	if _get_main_phase_index() >= 0 and not is_defeated():
		_mirror.start()


## Ein Feuerball hat dieses Siegel getroffen. Ein falsches schlägt auf die Figur zurück.
func hit_seal(seal: int) -> SealOrder.HitResult:
	if _seals == null:
		return SealOrder.HitResult.IGNORED
	var hit_result := _seals.register_hit(seal)
	if hit_result == SealOrder.HitResult.BACKLASH:
		_add_hit(
			MechanicHit.percent(
				CombatMechanic.Kind.SEAL_BACKLASH, _gameplay.seals.backlash_hp_share
			)
		)
	return hit_result


## Die Siegel (nur lesen; Treffer über `hit_seal`), `null` = keine.
func get_seals() -> SealOrder:
	return _seals


## Faktor auf Regeneration und Lebensraub der Figur: in den Zwischenphasen keine Heilung.
func get_player_healing_multiplier() -> float:
	return 0.0 if is_immune() else 1.0


## Die laufende Runenfolge (nur lesen), `null` = keine.
func get_runes() -> RuneSequence:
	return _runes


func get_rune_timer() -> MechanicTimer:
	return _rune_timer


## Das Spiegelschild (nur lesen).
func get_mirror() -> MirrorShield:
	return _mirror


func get_mirror_timer() -> MechanicTimer:
	return _mirror_timer


## Macht seine Berührung Schaden? Während einer Runenfolge und auf der Flucht nicht.
func has_contact_damage() -> bool:
	return _runes == null and _corridor == null and _maze == null


## Ist er zu sehen? Im Labyrinth nicht.
func is_present() -> bool:
	return _maze == null


## Der laufende Korridor, `null` = nicht seine Phase.
func get_corridor() -> EscapeCorridor:
	return _corridor


## Das laufende Labyrinth, `null` = nicht seine Phase.
func get_maze() -> MazeRun:
	return _maze


## Würfelt das Labyrinth neu (Debug); nur in seiner Phase.
func reroll_maze() -> void:
	if _phase == ArchivistPhase.Phase.ESCAPE_MAZE and not is_defeated():
		_create_maze()


## Reißen gerade alle Platten, weil die Flucht beginnt?
func has_cracked_all() -> bool:
	return _has_cracked_all


## Wo sich die Figur bewegen darf.
func get_play_rect() -> Rect2:
	if _corridor != null:
		return _corridor.get_play_rect()
	return _maze.get_play_rect() if _maze != null else _get_arena_rect()


## Was die Kamera zeigt.
func get_camera_rect() -> Rect2:
	if _corridor != null:
		return _corridor.get_view()
	return _maze.get_view() if _maze != null else _get_arena_rect()


## Der Boden, auf dem die Figur gerade läuft; `null` = nur der Bereich begrenzt sie (Korridor).
func get_player_floor() -> ArenaFloor:
	if _corridor != null:
		return null
	return _maze.get_floor() if _maze != null else _floor


## Zeigt er gerade eine Folge (Ansage und Leuchten)?
func is_showing_runes() -> bool:
	if _runes == null:
		return false
	var step := _runes.get_step()
	return step == RuneSequence.Step.ANNOUNCE or step == RuneSequence.Step.SHOW


## Springt an den Anfang eines Abschnitts (Debug-Build, PRD Abschnitt 13.1): Alle Mechaniken enden,
## Kampfzeit, Phase und Leben kommen aus der Config, alle Takte beginnen neu.
func jump_to(section: ArchivistSection.Section) -> void:
	if is_defeated():
		return
	var timeline := _gameplay.timeline
	_phase = ArchivistSection.get_phase(section)
	_fight_ms = timeline.get_section_start_s(section) * 1000.0
	_phase_ms = _fight_ms - timeline.get_phase_start_s(_phase) * 1000.0
	_hp = _get_jump_hp_share() * _max_hp
	_mover = BossMoverState.create_at(_start_position)
	_animation = ArchivistAnimation.new()
	_reset_bolts()
	_reset_mechanics()
	_mechanic_hits.clear()


## Der begehbare Boden der Arena.
func get_floor() -> ArenaFloor:
	return _floor


## Der laufende Abschnitt der Sprungliste.
func get_section() -> ArchivistSection.Section:
	if _phase != ArchivistPhase.Phase.DARKNESS:
		return int(_phase) as ArchivistSection.Section
	return (
		ArchivistSection.Section.ENRAGE_TEST
		if is_enrage_near()
		else ArchivistSection.Section.DARKNESS
	)


func get_phase() -> ArchivistPhase.Phase:
	return _phase


## Die Kampfzeit in Millisekunden (Boss-Zeit).
func get_fight_ms() -> float:
	return _fight_ms


## Ist die Zeit der Ansage vor der Wut gekommen?
func is_enrage_near() -> bool:
	var timeline := _gameplay.timeline
	return _fight_ms >= (timeline.enrage_at_s - timeline.enrage_warning_s) * 1000.0


func is_enraged() -> bool:
	return _fight_ms >= _gameplay.timeline.enrage_at_s * 1000.0


func is_immune() -> bool:
	return ArchivistPhase.is_interphase(_phase)


## Hat er die Grenze seiner Phase erreicht? Dann prallen Treffer bis zum Phasenende ab.
func is_protected() -> bool:
	return get_floor_hp() > 0.0 and _hp <= get_floor_hp()


## Das Leben, unter das er in dieser Phase nicht sinkt.
func get_floor_hp() -> float:
	var floors := _gameplay.life.phase_floors
	match _phase:
		ArchivistPhase.Phase.OPENING, ArchivistPhase.Phase.SEALS:
			return floors[0] * _max_hp
		ArchivistPhase.Phase.DARKNESS:
			return 0.0
	return floors[1] * _max_hp


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _max_hp


func is_defeated() -> bool:
	return _hp <= 0.0


## Die Mitte des Körpers (der Anker im Bild).
func get_position() -> Vector2:
	return _mover.position


func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(_mover.position + _gameplay.hitbox_offset, _gameplay.hitbox_radius)


## Zustand und Blick des Körpers (nur lesen; `consume_restart` holt die Szene ab).
func get_animation() -> ArchivistAnimation:
	return _animation


## Die Runengeschosse je Phase (nur lesen; den Takt führt `advance`).
func get_bolts() -> Dictionary[ArchivistPhase.Phase, ArcaneOrbAbility]:
	return _bolts.duplicate()


## Wie lange es bis zum nächsten Runengeschoss dauert, in Millisekunden; -1 in einer Phase ohne.
func get_ms_until_next_bolt() -> float:
	return _bolts[_phase].get_ms_until_next_cast() if _bolts.has(_phase) else -1.0


## Wie lange die Phase höchstens noch dauert, in Millisekunden.
func get_phase_remaining_ms() -> float:
	return _gameplay.timeline.get_phase_duration_s(_phase) * 1000.0 - _phase_ms


## Ist die Zeit der Phase um, beginnt die nächste; der Überhang zählt schon zu ihr. Sind die Siegel
## gebrochen oder der Ausgang erreicht, beginnt sie sofort; nach dem Zeitlimit stirbt die Figur.
## Eine gewonnene Hauptphase endet vorzeitig.
func _advance_phase() -> void:
	_shorten_won_phase()
	while _phase != ArchivistPhase.Phase.DARKNESS:
		var is_solved := _seals != null and _seals.is_done()
		is_solved = is_solved or _maze != null and _maze.has_escaped()
		if not is_solved and get_phase_remaining_ms() > 0.0:
			return
		if (_seals != null or _maze != null) and not is_solved:
			_add_hit(MechanicHit.damage_check())
		var was_in_maze := _maze != null
		_phase_ms -= _gameplay.timeline.get_phase_duration_s(_phase) * 1000.0
		_phase_ms = maxf(0.0, _phase_ms)
		_phase = (int(_phase) + 1) as ArchivistPhase.Phase
		if _bolts.has(_phase):
			_bolts[_phase] = ArcaneOrbAbility.create(_bolt_configs[_phase])
		_reset_mechanics()
		if was_in_maze:
			_mover = BossMoverState.create_at(_start_position)
			_player_target = _gameplay.maze.return_position


## Ist die Phasengrenze erreicht und eine Runenfolge geschafft, endet Phase 1 sofort, Phase 2 nach
## der Warnung des Einsturzes (Wunsch von Daniel, 25.11.2026). Eine laufende Runenfolge und ein
## gezeigtes Zeichen gehen erst zu Ende.
func _shorten_won_phase() -> void:
	if not _is_phase_won() or _has_cracked_all or _runes != null or _sigil != null:
		return
	var rest_s := 0.0 if _phase == ArchivistPhase.Phase.OPENING else _gameplay.corridor.warning_s
	var rest_ms := minf(rest_s * 1000.0, get_phase_remaining_ms())
	_phase_ms = _gameplay.timeline.get_phase_duration_s(_phase) * 1000.0 - rest_ms


## Ist die Grenze dieser Hauptphase erreicht und eine ihrer Runenfolgen geschafft? Dann beginnt
## nichts Neues mehr.
func _is_phase_won() -> bool:
	return _get_main_phase_index() >= 0 and is_protected() and _has_finished_runes


## Runenfolge und Spiegelschild enden, ihre Takte beginnen mit der Phase neu.
func _reset_mechanics() -> void:
	_runes = null
	_rune_timer = null
	_has_finished_runes = false
	_mirror.stop()
	_mirror_timer = null
	_new_reflections = 0
	_windows = MechanicWindows.create(_gameplay.timeline.min_gap_between_big_mechanics_s)
	_is_rune_due = false
	_is_sigil_due = false
	_is_strike_due = false
	_sigil = null
	_sigil_timer = null
	_strike_timer = null
	_strike_count = 0
	_player_target = Vector2.INF
	# Jede Phase beginnt auf ganzem Boden.
	_floor.fill(ArenaFloor.CellKind.FLOOR)
	_collapse = FloorCollapse.create(_gameplay.floor_collapse, _floor)
	_has_cracked_all = false
	_lights = _create_lights() if _phase == ArchivistPhase.Phase.DARKNESS else null
	_corridor = null
	_maze = null
	if has_terrain and _phase == ArchivistPhase.Phase.ESCAPE_CORRIDOR:
		_corridor = EscapeCorridor.create(
			_gameplay.corridor, _gameplay.tile_size, _get_arena_rect().size
		)
		_player_target = _corridor.get_start_position()
	if has_terrain and _phase == ArchivistPhase.Phase.ESCAPE_MAZE:
		_create_maze()
	_seals = _create_seals() if _phase == ArchivistPhase.Phase.SEALS else null
	var phase_index := _get_main_phase_index()
	if phase_index < 0:
		return
	var rune_phase := _gameplay.rune_sequence.phases[phase_index]
	_rune_timer = MechanicTimer.create(
		rune_phase.first_s, rune_phase.interval_s, rune_phase.max_count
	)
	var mirror := _gameplay.mirror_shield
	_mirror_timer = MechanicTimer.create(mirror.first_s, mirror.interval_s_by_phase[phase_index])
	var sigil := _gameplay.sigil
	if _phase == ArchivistPhase.Phase.DECAY:
		_sigil_timer = MechanicTimer.create(sigil.first_s_decay, sigil.interval_s)
		var collapse := _gameplay.floor_collapse
		_strike_timer = MechanicTimer.create(collapse.first_s, collapse.interval_s)
	if _phase == ArchivistPhase.Phase.DARKNESS:
		_sigil_timer = MechanicTimer.create(sigil.first_s_darkness, sigil.interval_s)


## Das Labyrinth liegt rechts vom Ende des Korridors, auf seiner Höhe.
func _create_maze() -> void:
	var view_size := _get_arena_rect().size
	var corridor := EscapeCorridor.get_area_of(_gameplay.corridor, _gameplay.tile_size)
	var corner := Vector2(corridor.end.x, corridor.get_center().y - view_size.y / 2.0)
	_maze = MazeRun.create(_gameplay.maze, Rect2(corner, view_size), _gameplay.tile_size, rng)
	_mover = BossMoverState.create_at(_start_position)
	_player_target = _maze.get_start_position()


func _get_arena_rect() -> Rect2:
	return Rect2(_floor.origin, Vector2(_floor.size) * _floor.cell_size)


func _create_lights() -> DarknessLights:
	var centers: Array[Vector2] = []
	for tile in _gameplay.darkness.lantern_tiles:
		centers.append(_floor.get_center(tile))
	return DarknessLights.create(_gameplay.darkness, centers)


func _create_seals() -> SealOrder:
	var centers: Array[Vector2] = []
	for tile in _gameplay.seals.tiles:
		centers.append(_floor.get_center(tile))
	return SealOrder.create(_gameplay.seals, centers, rng)


func _advance_mechanics(delta_ms: float, player_center: Vector2) -> void:
	if _seals != null:
		_seals.advance(delta_ms)
	if _lights != null:
		_lights.advance(delta_ms)
	_mirror.advance(delta_ms)
	if _runes != null and _runes.advance(delta_ms, player_center):
		_add_hit(MechanicHit.lethal(CombatMechanic.Kind.RUNE_WAVE))
	if _runes != null and _runes.is_done():
		_runes = null
		_has_finished_runes = true
	if _mirror_timer != null and _mirror_timer.advance(delta_ms):
		start_mirror()
	_advance_sigil(delta_ms, player_center)
	_is_rune_due = _is_rune_due or _rune_timer != null and _rune_timer.advance(delta_ms)
	_is_sigil_due = _is_sigil_due or _sigil_timer != null and _sigil_timer.advance(delta_ms)
	_is_strike_due = _is_strike_due or _strike_timer != null and _strike_timer.advance(delta_ms)
	_start_due_mechanics()


func _advance_sigil(delta_ms: float, player_center: Vector2) -> void:
	if _sigil == null:
		return
	if _sigil.advance(delta_ms, _get_crystal_places(), player_center, rng):
		_add_hit(MechanicHit.lethal(CombatMechanic.Kind.SIGIL_COLLAPSE))
	if _sigil.get_step() == SigilMemory.Step.DONE:
		_sigil = null


## Heile Platten, die weit genug vom Rand und in Phase 3 von den Laternen liegen.
func _get_crystal_places() -> Array[Vector2]:
	var inner := Rect2(_floor.origin, Vector2(_floor.size) * _floor.cell_size).grow(
		-_gameplay.sigil.min_edge_distance
	)
	var places := _collapse.get_whole_centers().filter(inner.has_point)
	if _lights == null:
		return places
	return places.filter(_is_clear_of_lanterns)


func _is_clear_of_lanterns(place: Vector2) -> bool:
	for lantern in _lights.get_count():
		if place.distance_to(_lights.get_center(lantern)) < _gameplay.darkness.crystal_clearance:
			return false
	return true


## Was fällig ist und dessen gefährliches Fenster Abstand zu den anderen hält, beginnt; sonst wartet
## es (PRD 5.12). Eine Runenfolge wartet auch, bis keine Platte mehr reißt.
func _start_due_mechanics() -> void:
	if _has_cracked_all or _is_phase_won():
		return
	if _is_rune_due and _runes == null and not _collapse.is_cracking():
		var rune_window := _get_rune_window()
		if _windows.allows(rune_window.x, rune_window.y):
			_is_rune_due = false
			start_runes()
	if _is_sigil_due and _sigil == null:
		var sigil := _gameplay.sigil
		var start_ms := _phase_ms + (sigil.announce_s + sigil.show_s + sigil.delay_s) * 1000.0
		if _windows.allows(start_ms, start_ms + sigil.window_s * 1000.0):
			_is_sigil_due = false
			start_sigil()
	var strike_end_ms := _phase_ms + _gameplay.floor_collapse.warning_s * 1000.0
	if _is_strike_due and _windows.allows(_phase_ms, strike_end_ms):
		_is_strike_due = false
		start_strike()


## Anfang und Ende der Wellen, wenn die Runenfolge jetzt beginnt (Millisekunden der Phase).
func _get_rune_window() -> Vector2:
	var runes := _gameplay.rune_sequence
	var phase := runes.phases[_get_main_phase_index()]
	var start_ms := (
		_phase_ms + (runes.announce_s + phase.length * phase.light_s + runes.gather_s) * 1000.0
	)
	return Vector2(start_ms, start_ms + (phase.length - 1) * phase.wave_gap_s * 1000.0)


## Platten reißen und fallen. Steht die Mitte der Figur über dem Abgrund, stürzt sie.
func _advance_floor(delta_ms: float) -> void:
	_collapse.advance(delta_ms)
	_crack_all_if_due()
	if _corridor != null or _maze != null or _floor.is_walkable_at(_player_center):
		return
	var collapse := _gameplay.floor_collapse
	_add_hit(
		MechanicHit.percent_then_invulnerable(
			CombatMechanic.Kind.FLOOR_FALL,
			collapse.fall_hp_share,
			collapse.fall_invulnerability_s * 1000.0,
			true
		)
	)
	_player_target = _collapse.get_rescue_point(_player_center)


## Kurz vor der Flucht reißen alle Platten; sie fallen erst mit dem Ende der Phase.
func _crack_all_if_due() -> void:
	if _phase != ArchivistPhase.Phase.DECAY or not has_terrain or _has_cracked_all:
		return
	if get_phase_remaining_ms() > _gameplay.corridor.warning_s * 1000.0:
		return
	_has_cracked_all = true
	_collapse.crack_all(get_phase_remaining_ms() + 1.0)


## Korridor und Labyrinth. Steht die Figur noch nicht dort, warten sie.
func _advance_escape(delta_ms: float, player: CircleHitbox) -> void:
	if _player_target.is_finite():
		return
	if _corridor != null:
		_advance_corridor(delta_ms, player)
	if _maze == null:
		return
	_maze.advance(delta_ms, player)
	if _maze.is_beam_touching():
		var maze := _gameplay.maze
		_add_hit(
			MechanicHit.percent_then_invulnerable(
				CombatMechanic.Kind.MAZE_BEAM,
				maze.beam_hp_share,
				maze.beam_invulnerability_s * 1000.0
			)
		)


func _advance_corridor(delta_ms: float, player: CircleHitbox) -> void:
	var config := _gameplay.corridor
	_corridor.advance(delta_ms, player, rng)
	for hit in _corridor.consume_hits():
		_add_hit(
			MechanicHit.percent_then_invulnerable(
				CombatMechanic.Kind.CORRIDOR_PAGES,
				config.hit_hp_share,
				config.hit_invulnerability_s * 1000.0
			)
		)
	for tick in _corridor.consume_void_ticks():
		_add_hit(
			MechanicHit.percent(
				CombatMechanic.Kind.CORRIDOR_VOID,
				config.void_hp_share_per_s * config.void_tick_s,
				true
			)
		)
	if _corridor.consume_casts() > 0:
		_animation.trigger_attack()


## Die Phase 1, 2 oder 3 als Index 0 bis 2; -1 in einer Zwischenphase.
func _get_main_phase_index() -> int:
	return (
		[ArchivistPhase.Phase.OPENING, ArchivistPhase.Phase.DECAY, ArchivistPhase.Phase.DARKNESS]
		. find(_phase)
	)


func _get_held_state() -> ArchivistAnimation.State:
	match _mirror.get_step():
		MirrorShield.Step.ANNOUNCE:
			return ArchivistAnimation.State.SHIELD_UP
		MirrorShield.Step.ACTIVE:
			return ArchivistAnimation.State.SHIELD_LOOP
	if is_showing_runes():
		return ArchivistAnimation.State.RUNE_HOLD
	return _get_book_state()


## Das Buch über dem Kopf: beim Zeigen der Siegel und des Zeichens.
func _get_book_state() -> ArchivistAnimation.State:
	var is_raising := _seals != null and _seals.get_step() == SealOrder.Step.ANNOUNCE
	is_raising = is_raising or _sigil != null and _sigil.get_step() == SigilMemory.Step.ANNOUNCE
	if is_raising:
		return ArchivistAnimation.State.ATTACK02
	var is_showing := _seals != null and _seals.get_step() == SealOrder.Step.SHOW
	is_showing = is_showing or _sigil != null and _sigil.get_step() == SigilMemory.Step.SHOW
	return ArchivistAnimation.State.CHANNEL if is_showing else ArchivistAnimation.State.IDLE


## Wie oft er jetzt wirft (1 = normal): während der Wellen seltener oder gar nicht.
func _get_bolt_rate() -> float:
	if _runes == null or _runes.get_step() != RuneSequence.Step.WAVES:
		return 1.0
	return _gameplay.bolt.rate_during_waves[_get_main_phase_index()]


## Alle Fächer fliegen; werfen darf nur der der laufenden Phase.
func _advance_bolts(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	var rate := _get_bolt_rate()
	var muzzle := _mover.position + _visual.get_muzzle_offset(_animation.facing_right)
	for phase in _bolts:
		var tick := _bolts[phase].advance(
			delta_ms,
			muzzle,
			player,
			arena_size,
			1.0 / rate if rate > 0.0 else 1.0,
			_visual.get_attack_release_delay_ms(),
			phase == _phase and rate > 0.0,
			_bolt_configs[phase].enabled
		)
		if tick.did_cast:
			_animation.trigger_attack()
		damage += tick.damage_to_player
	return damage


## Ein Treffer an der Figur, wenn der Filter der Simulation ihn durchlässt.
func _add_hit(hit: MechanicHit) -> void:
	if hit.passes(hit_filter):
		_mechanic_hits.append(hit)


func _reset_bolts() -> void:
	for phase in _bolt_configs:
		_bolts[phase] = ArcaneOrbAbility.create(_bolt_configs[phase])


func _get_jump_hp_share() -> float:
	var floors := _gameplay.life.phase_floors
	match _phase:
		ArchivistPhase.Phase.OPENING:
			return 1.0
		ArchivistPhase.Phase.SEALS, ArchivistPhase.Phase.DECAY:
			return floors[0]
	return floors[1]
