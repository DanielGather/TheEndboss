# gdlint: disable=max-public-methods
class_name ArchivistState
extends RefCounted
## Der Archivar als Entscheidung (PRD Boss4_Archivar): Leben mit Phasengrenzen, Phasen nach Zeit,
## Wut, Bewegung, Runengeschoss, Runenfolge, Spiegelschild, Siegel und der Debug-Sprung. Die
## Szene (`ArchivistBoss`) zeigt ihn.
##
## Noch nicht gebaut: Korridor und Labyrinth haben noch keine Mechanik; sie laufen nach ihrem
## Zeitlimit ab, ohne zu töten. Alle Zeiten sind Boss-Zeit (mit „Hastig“ läuft sie schneller).

## Entscheidet je Mechanik, ob ihr Treffer die Figur erreicht (nur die Balancing-Simulation setzt
## einen; `null` = jeder Treffer zählt).
var hit_filter: PlayerHitFilter = null
## Die Zufallsquelle der Mechaniken (Regel 5); wer den Kampf führt, setzt sie.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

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
var _mirror: MirrorShield
var _mirror_timer: MechanicTimer = null
var _new_reflections: int = 0
## Die Siegel (`null` = nicht ihre Phase).
var _seals: SealOrder = null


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
	_advance_phase()
	_advance_mechanics(delta_ms, player.center)
	# Bei den Siegeln schwebt er in der Mitte, eine Runenfolge räumt er und wartet neben ihr.
	if _seals != null:
		_mover = ArchivistMover.move_to(_mover, delta_ms, arena_size / 2.0, _gameplay.movement)
	elif _runes != null:
		_mover = ArchivistMover.leave_grid(_mover, delta_ms, _runes.get_grid(), _gameplay.movement)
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


## Macht seine Berührung Schaden? Während einer Runenfolge nicht.
func has_contact_damage() -> bool:
	return _runes == null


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
	_floor.fill(ArenaFloor.CellKind.FLOOR)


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
## gebrochen, beginnt sie sofort; sind sie es nach dem Zeitlimit nicht, stirbt die Figur.
func _advance_phase() -> void:
	while _phase != ArchivistPhase.Phase.DARKNESS:
		var are_seals_done := _seals != null and _seals.is_done()
		if not are_seals_done and get_phase_remaining_ms() > 0.0:
			return
		if _seals != null and not are_seals_done:
			_add_hit(MechanicHit.damage_check())
		_phase_ms -= _gameplay.timeline.get_phase_duration_s(_phase) * 1000.0
		_phase_ms = maxf(0.0, _phase_ms)
		_phase = (int(_phase) + 1) as ArchivistPhase.Phase
		if _bolts.has(_phase):
			_bolts[_phase] = ArcaneOrbAbility.create(_bolt_configs[_phase])
		_reset_mechanics()


## Runenfolge und Spiegelschild enden, ihre Takte beginnen mit der Phase neu.
func _reset_mechanics() -> void:
	_runes = null
	_rune_timer = null
	_mirror.stop()
	_mirror_timer = null
	_new_reflections = 0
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


func _create_seals() -> SealOrder:
	var centers: Array[Vector2] = []
	for tile in _gameplay.seals.tiles:
		centers.append(_floor.get_center(tile))
	return SealOrder.create(_gameplay.seals, centers, rng)


func _advance_mechanics(delta_ms: float, player_center: Vector2) -> void:
	if _seals != null:
		_seals.advance(delta_ms)
	_mirror.advance(delta_ms)
	if _runes != null and _runes.advance(delta_ms, player_center):
		_add_hit(MechanicHit.lethal(CombatMechanic.Kind.RUNE_WAVE))
	if _runes != null and _runes.is_done():
		_runes = null
	if _rune_timer != null and _rune_timer.advance(delta_ms):
		start_runes()
	if _mirror_timer != null and _mirror_timer.advance(delta_ms):
		start_mirror()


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
	if _seals != null and _seals.get_step() == SealOrder.Step.ANNOUNCE:
		return ArchivistAnimation.State.ATTACK02
	if _seals != null and _seals.get_step() == SealOrder.Step.SHOW:
		return ArchivistAnimation.State.CHANNEL
	return ArchivistAnimation.State.IDLE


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
