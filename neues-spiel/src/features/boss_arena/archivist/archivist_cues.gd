class_name ArchivistCues
extends RefCounted
## Töne des Archivars (PRD Boss4_Archivar, Abschnitt 13), wie `SoulShepherdCues`: Die Szene ruft
## `observe` nach jedem Schritt, der Ton erklingt beim Wechsel. Je leuchtendem Runenfeld steigt der
## Ton, damit man sich die Folge auch mit den Ohren merkt. Treffer, Wellen und Schläge spielt die
## Szene dort, wo sie sie zeigt.

## Die Tonleiter der Runenfelder, in Halbtönen.
var _rune_semitones: Array[int] = []
var _runes: RuneSequence = null
var _lit_field: int = -1
var _lit_count: int = 0
var _was_mirror_up: bool = false
var _is_sign_shown: bool = false
var _has_cracked_all: bool = false
var _pattern: int = -1
var _phase: ArchivistPhase.Phase = ArchivistPhase.Phase.OPENING
var _is_music_dark: bool = false
var _enrage_second: int = -1


static func create(rune_semitones: Array[int]) -> ArchivistCues:
	var cues := ArchivistCues.new()
	cues._rune_semitones = rune_semitones
	return cues


## Vergleicht den Zustand mit dem des letzten Schritts. `enrage_s` ist die Zeit bis zur Wut.
func observe(state: ArchivistState, enrage_s: float) -> void:
	_observe_runes(state.get_runes())
	var is_mirror_up := state.get_mirror().get_step() == MirrorShield.Step.ANNOUNCE
	if is_mirror_up and not _was_mirror_up:
		AudioService.play(SoundEvent.Id.ARCHIVIST_MIRROR_UP)
	_was_mirror_up = is_mirror_up
	var sigil := state.get_sigil()
	var is_shown := sigil != null and sigil.get_step() == SigilMemory.Step.SHOW
	if is_shown and not _is_sign_shown:
		AudioService.play(SoundEvent.Id.ARCHIVIST_SIGN_SHOWN)
	_is_sign_shown = is_shown
	if state.has_cracked_all() and not _has_cracked_all:
		AudioService.play(SoundEvent.Id.ARCHIVIST_PLATE_CRACK)
	_has_cracked_all = state.has_cracked_all()
	_observe_escape(state)
	_observe_enrage(state, enrage_s)


func _observe_runes(runes: RuneSequence) -> void:
	if runes != _runes:
		_runes = runes
		_lit_field = -1
		_lit_count = 0
	if runes == null or runes.get_lit_field() == _lit_field:
		return
	_lit_field = runes.get_lit_field()
	if _lit_field < 0:
		return
	if _lit_count == 0 and runes.is_reversed():
		AudioService.play(SoundEvent.Id.ARCHIVIST_RUNE_REVERSE)
	var note := _rune_semitones[mini(_lit_count, _rune_semitones.size() - 1)]
	var pitch := pow(2.0, note / 12.0)
	AudioService.play(SoundEvent.Id.ARCHIVIST_RUNE_LIT, pitch)
	_lit_count += 1


func _observe_escape(state: ArchivistState) -> void:
	var corridor := state.get_corridor()
	var pattern := corridor.get_pattern_index() if corridor != null else -1
	if pattern > _pattern:
		AudioService.play(SoundEvent.Id.ARCHIVIST_CORRIDOR_PATTERN)
	_pattern = pattern
	var phase := state.get_phase()
	if _phase == ArchivistPhase.Phase.ESCAPE_MAZE and phase == ArchivistPhase.Phase.DARKNESS:
		AudioService.play(SoundEvent.Id.ARCHIVIST_MAZE_EXIT)
	_phase = phase
	_switch_music(phase == ArchivistPhase.Phase.DARKNESS)


## In der letzten Phase wird die Musik bedrohlich. Den Beginn setzt die Hauptszene.
func _switch_music(is_dark: bool) -> void:
	if is_dark == _is_music_dark:
		return
	_is_music_dark = is_dark
	AudioService.set_ambience(
		AmbienceScene.Id.BOSS_ARCHIVIST_DARK if is_dark else AmbienceScene.Id.BOSS_ARCHIVIST
	)


## Ein Schlag je Sekunde, solange die Wut naht.
func _observe_enrage(state: ArchivistState, enrage_s: float) -> void:
	var second := ceili(enrage_s) if state.is_enrage_near() else -1
	if second != _enrage_second and second > 0:
		AudioService.play(SoundEvent.Id.ARCHIVIST_ENRAGE_TICK)
	_enrage_second = second
