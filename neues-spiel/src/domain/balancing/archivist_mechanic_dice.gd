class_name ArchivistMechanicDice
extends RefCounted
## Würfelt für die Simulation die Mechaniken des Archivars, deren Geometrie sie nicht kennt (PRD
## Boss4_Archivar, Abschnitt 11): je Spiegelschild, Siegel, Zeichen, Arena-Schlag, Muster im
## Korridor, Leere und Suchstrahl einmal gegen die Ausweich-Chance, dazu einmal je Labyrinth, ob die
## Figur rechtzeitig hinausfindet. Wer die Würfe verliert, bekommt denselben Treffer wie im Spiel.

## Verlorene Würfe seit dem letzten Abholen.
var _hits: Array[MechanicHit] = []
var _gameplay: ArchivistGameplayConfig
var _maze_escape_chance: float
var _phase: ArchivistPhase.Phase = ArchivistPhase.Phase.OPENING
var _was_mirror_active: bool = false
var _rolled_sigil: SigilMemory = null
## Das Siegel, für das schon gewürfelt ist; -1 = noch keines.
var _rolled_seal: int = -1
var _strike_timer: MechanicTimer = null
## Wann die Muster des Korridors beginnen (Millisekunden der Phase), die noch kommen.
var _pattern_starts_ms: Array[float] = []
var _is_lost_in_maze: bool = false
var _phase_ms: float = 0.0


static func create(
	gameplay: ArchivistGameplayConfig, maze_escape_chance: float
) -> ArchivistMechanicDice:
	var dice := ArchivistMechanicDice.new()
	dice._gameplay = gameplay
	dice._maze_escape_chance = maze_escape_chance
	return dice


## Ein Frame nach dem Zustand. Ein falsches Siegel trifft den Zustand selbst (alle wieder ganz).
func advance(
	delta_ms: float, state: ArchivistState, hit_filter: PlayerHitFilter, rng: RandomNumberGenerator
) -> void:
	if state.get_phase() != _phase:
		_enter_phase(state.get_phase(), hit_filter, rng)
	_phase_ms += delta_ms
	_roll_mirror(state, hit_filter)
	_roll_sigil(state, hit_filter)
	_roll_seal(state, hit_filter)
	_roll_strikes(delta_ms, hit_filter)
	_roll_patterns(hit_filter)


func pull_hits() -> Array[MechanicHit]:
	var hits := _hits
	_hits = []
	return hits


func _enter_phase(
	phase: ArchivistPhase.Phase, hit_filter: PlayerHitFilter, rng: RandomNumberGenerator
) -> void:
	if _is_lost_in_maze:
		_hits.append(MechanicHit.damage_check())
	_phase = phase
	_phase_ms = 0.0
	_is_lost_in_maze = false
	_rolled_seal = -1
	_strike_timer = null
	_pattern_starts_ms.clear()
	match phase:
		ArchivistPhase.Phase.DECAY:
			var collapse := _gameplay.floor_collapse
			_strike_timer = MechanicTimer.create(collapse.first_s, collapse.interval_s)
		ArchivistPhase.Phase.ESCAPE_CORRIDOR:
			_enter_corridor(hit_filter)
		ArchivistPhase.Phase.ESCAPE_MAZE:
			var maze := _gameplay.maze
			_is_lost_in_maze = rng.randf() >= _maze_escape_chance
			_roll(
				MechanicHit.percent(CombatMechanic.Kind.MAZE_BEAM, maze.beam_hp_share), hit_filter
			)


## Ein Wurf gegen die Leere je Korridor; verloren kostet sie eine Sekunde lang Leben.
func _enter_corridor(hit_filter: PlayerHitFilter) -> void:
	var corridor := _gameplay.corridor
	_roll(
		MechanicHit.percent(CombatMechanic.Kind.CORRIDOR_VOID, corridor.void_hp_share_per_s, true),
		hit_filter
	)
	var start_ms := 0.0
	for pattern in corridor.patterns:
		_pattern_starts_ms.append(start_ms)
		start_ms += pattern.duration_s * 1000.0


func _roll_mirror(state: ArchivistState, hit_filter: PlayerHitFilter) -> void:
	var is_active := state.get_mirror().is_active()
	if is_active and not _was_mirror_active:
		_roll(
			MechanicHit.percent(
				CombatMechanic.Kind.MIRROR_REFLECT, _gameplay.mirror_shield.reflect_hp_share, true
			),
			hit_filter
		)
	_was_mirror_active = is_active


## Hat sie sich das Zeichen falsch gemerkt, zerstört sie den falschen Kristall.
func _roll_sigil(state: ArchivistState, hit_filter: PlayerHitFilter) -> void:
	var sigil := state.get_sigil()
	if sigil == null or sigil == _rolled_sigil or sigil.get_step() != SigilMemory.Step.CRYSTALS:
		return
	_rolled_sigil = sigil
	_roll(MechanicHit.lethal(CombatMechanic.Kind.SIGIL_COLLAPSE), hit_filter)


## Jedes Siegel einmal; nach einem Rückschlag kommen alle noch einmal dran.
func _roll_seal(state: ArchivistState, hit_filter: PlayerHitFilter) -> void:
	var seals := state.get_seals()
	if seals == null or seals.get_step() != SealOrder.Step.BREAK:
		return
	var next_seal := seals.get_next_seal()
	if next_seal == _rolled_seal:
		return
	_rolled_seal = next_seal
	var hit := MechanicHit.percent(
		CombatMechanic.Kind.SEAL_BACKLASH, _gameplay.seals.backlash_hp_share
	)
	if not _roll(hit, hit_filter):
		return
	for seal in seals.get_count():
		if seal != next_seal and not seals.is_broken(seal):
			seals.register_hit(seal)
			_rolled_seal = -1
			return


func _roll_strikes(delta_ms: float, hit_filter: PlayerHitFilter) -> void:
	if _strike_timer == null or not _strike_timer.advance(delta_ms):
		return
	var collapse := _gameplay.floor_collapse
	var hit := MechanicHit.percent_then_invulnerable(
		CombatMechanic.Kind.FLOOR_FALL,
		collapse.fall_hp_share,
		collapse.fall_invulnerability_s * 1000.0,
		true
	)
	_roll(hit, hit_filter)


func _roll_patterns(hit_filter: PlayerHitFilter) -> void:
	while not _pattern_starts_ms.is_empty() and _phase_ms >= _pattern_starts_ms[0]:
		_pattern_starts_ms.pop_front()
		var corridor := _gameplay.corridor
		var hit := MechanicHit.percent_then_invulnerable(
			CombatMechanic.Kind.CORRIDOR_PAGES,
			corridor.hit_hp_share,
			corridor.hit_invulnerability_s * 1000.0
		)
		_roll(hit, hit_filter)


## `true`, wenn der Treffer ankommt.
func _roll(hit: MechanicHit, hit_filter: PlayerHitFilter) -> bool:
	if not hit.passes(hit_filter):
		return false
	_hits.append(hit)
	return true
