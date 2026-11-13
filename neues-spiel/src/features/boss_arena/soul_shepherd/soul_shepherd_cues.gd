class_name SoulShepherdCues
extends RefCounted
## Ansagen und Töne des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 10), wie `WarlockAudioCues`:
## Die Szene ruft `observe` nach jedem Schritt, der Ton erklingt beim Wechsel, nicht in jedem Bild.
## Portal einer Opferseele (`SOUL_PORTAL`, Ansage), Beginn einer Seelenernte (`BOSS_CAST`, Ansage),
## Zauberbeginn des Knochengefängnisses (`BOSS_CAST`), Käfig schließt (`CAGE_CLOSED`, Ansage),
## Warnung der Seelenflut (`BOSS_WALL_WARNING`, Ansage), Beginn des Berserkers (`BOSS_ENRAGE`,
## Ansage) und „Zauber fast voll“ (`CAST_ALMOST_FULL`) bei Ernte und Berserker. Ankunft der Seele,
## zerstörte Anker und den Einschlag spielt die Szene dort, wo sie die Ereignisse zeigt.

var _ui: SoulShepherdUiConfig = null
var _seen_soul_ids: Dictionary[int, bool] = {}
var _last_harvest: SoulHarvest = null
var _was_cage_casting: bool = false
var _was_cage_closed: bool = false
var _was_flood_warning: bool = false
var _was_berserk: bool = false
var _is_harvest_cue_armed: bool = true
var _is_berserk_cue_armed: bool = true


static func create(ui: SoulShepherdUiConfig) -> SoulShepherdCues:
	var cues := SoulShepherdCues.new()
	cues._ui = ui
	return cues


## Vergleicht den Zustand mit dem des letzten Schritts, spielt die Töne dessen, was neu begann, und
## gibt die Ansagen zurück (leer, wenn sie abgeschaltet sind).
func observe(state: SoulShepherdState) -> Array[String]:
	var announcements: Array[String] = []
	_observe_souls(state.get_souls(), announcements)
	_observe_harvest(state.get_harvest(), announcements)
	_observe_cage(state.get_bone_cage(), announcements)
	_observe_flood(state.get_soul_flood(), announcements)
	_observe_berserk(state.get_berserk(), announcements)
	if not _ui.announcements_enabled:
		announcements.clear()
	return announcements


func _observe_souls(souls: SacrificeSoulAbility, announcements: Array[String]) -> void:
	for soul in souls.get_souls():
		if _seen_soul_ids.has(soul.id):
			continue
		_seen_soul_ids[soul.id] = true
		AudioService.play(SoundEvent.Id.SOUL_PORTAL)
		announcements.append(_ui.announce_soul)


func _observe_harvest(harvest: SoulHarvest, announcements: Array[String]) -> void:
	if harvest != null and harvest != _last_harvest:
		AudioService.play(SoundEvent.Id.BOSS_CAST)
		announcements.append(_ui.announce_harvest)
		_is_harvest_cue_armed = true
	_last_harvest = harvest
	if harvest == null or harvest.get_state() != SoulHarvest.State.CHANNELING:
		return
	_is_harvest_cue_armed = _play_when_almost_full(
		harvest.get_cast_progress(), _is_harvest_cue_armed
	)


func _observe_cage(ability: BoneCageAbility, announcements: Array[String]) -> void:
	var cage := ability.get_cage()
	var is_casting := cage != null and cage.state == BoneCage.State.CASTING
	var is_closed := cage != null and cage.state == BoneCage.State.CLOSED
	if is_casting and not _was_cage_casting:
		AudioService.play(SoundEvent.Id.BOSS_CAST)
	if is_closed and not _was_cage_closed:
		AudioService.play(SoundEvent.Id.CAGE_CLOSED)
		announcements.append(_ui.announce_cage)
	_was_cage_casting = is_casting
	_was_cage_closed = is_closed


func _observe_flood(flood: SweepWallAbility, announcements: Array[String]) -> void:
	var is_warning := flood.get_state() == SweepWallAbility.State.TELEGRAPH
	if is_warning and not _was_flood_warning:
		AudioService.play(SoundEvent.Id.BOSS_WALL_WARNING)
		announcements.append(_ui.announce_flood)
	_was_flood_warning = is_warning


func _observe_berserk(berserk: Berserk, announcements: Array[String]) -> void:
	var is_berserk := berserk.is_active()
	if is_berserk and not _was_berserk:
		AudioService.play(SoundEvent.Id.BOSS_ENRAGE)
		announcements.append(_ui.announce_berserk)
	_was_berserk = is_berserk
	if is_berserk:
		_is_berserk_cue_armed = _play_when_almost_full(
			berserk.get_progress(), _is_berserk_cue_armed
		)


## Spielt „Zauber fast voll“ einmal, sobald der Fortschritt die Schwelle erreicht; unter der
## Schwelle ist der Ton wieder bereit (ein neuer Zauber). Gibt zurück, ob er noch bereit ist.
func _play_when_almost_full(progress: float, is_armed: bool) -> bool:
	if progress < _ui.cast_almost_full_fraction:
		return true
	if is_armed:
		AudioService.play(SoundEvent.Id.CAST_ALMOST_FULL)
	return false
