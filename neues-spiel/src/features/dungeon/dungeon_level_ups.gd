class_name DungeonLevelUps
extends RefCounted
## Der Ablauf der Level-ups eines Dungeon-Laufs (`resolvePendingLevelUps` und `chooseUpgrade` der
## Referenz): Karten aus dem `UpgradeRoller` anbieten (der Lauf pausiert, wenn die Config es will),
## eine Wahl annehmen, neu würfeln, und im Debug-Build ein Upgrade direkt geben. Aus der Welt
## herausgelöst, damit sie Platz behält (Wunsch von Daniel vom 20.11.2026, reiner Umbau). Was eine
## Wahl bewirkt (Heilung, Werte, Fähigkeiten), entscheidet die Welt (`apply_option`). Zustand eines
## Laufs. Eine fällige Wegmarke (`DungeonWaypoints`) kommt vor dem Level-up ihres Levels.

## Karten liegen zur Wahl (nach dem Würfeln und nach dem Neu-Würfeln).
signal offered(choices: Array[AbilityUpgradeOption])
## Die Wahl ist getroffen und kein weiteres Level-up wartet: Der Lauf geht weiter.
signal resumed

## Dev-Panel: nur legendäre Karten anbieten.
var only_legendary: bool = false

var _content: DungeonContent
var _run: DungeonRun
var _overlay: LevelUpOverlay
var _rng: RandomNumberGenerator
var _is_debug_build: bool
var _set_paused: Callable
var _apply_option: Callable
var _offered: Array[AbilityUpgradeOption] = []
## Die Wegmarken des Laufs (`attach_waypoints`); `null` = keine.
var _waypoints: DungeonWaypoints = null
## Die Karten des Laufs mit den Namen des Elements (`CardLabels`), beim ersten Gebrauch gebaut.
var _run_options: Array[AbilityUpgradeOption] = []


## `set_paused(bool)` pausiert den Baum, `apply_option(AbilityUpgradeOption)` wendet eine Wahl an.
static func create(
	content: DungeonContent,
	run: DungeonRun,
	overlay: LevelUpOverlay,
	rng: RandomNumberGenerator,
	is_debug_build: bool,
	set_paused: Callable,
	apply_option: Callable
) -> DungeonLevelUps:
	var level_ups := DungeonLevelUps.new()
	level_ups._content = content
	level_ups._run = run
	level_ups._overlay = overlay
	level_ups._rng = rng
	level_ups._is_debug_build = is_debug_build
	level_ups._set_paused = set_paused
	level_ups._apply_option = apply_option
	overlay.reroll_requested.connect(level_ups.reroll)
	overlay.banish_requested.connect(level_ups.banish)
	overlay.decline_requested.connect(level_ups.decline)
	return level_ups


## Die Upgrades, die gerade zur Wahl stehen (eine Kopie; leer, wenn kein Level-up wartet).
func get_offered() -> Array[AbilityUpgradeOption]:
	return _offered.duplicate()


## Hängt die Wegmarken an (PRD Karten, Builds und Entwicklungen 10): Ihr Fenster ist `overlay`,
## die Freischaltungen liest sie bei der ersten fälligen Wegmarke aus dem Spielstand.
func attach_waypoints(overlay: WaypointOverlay) -> void:
	var state := _run.get_leveling().get_upgrades()
	_waypoints = DungeonWaypoints.create(
		_content.waypoints,
		state,
		overlay,
		_rng,
		_content.dungeon_config.pause_on_level_up,
		_set_paused,
		_apply_option
	)
	_waypoints.closed.connect(_on_waypoint_closed)


## Die Wegmarken des Laufs, oder `null` ohne.
func get_waypoints() -> DungeonWaypoints:
	return _waypoints


## Ein Frame der Welt (Millisekunden): Die Zeitlupe einer Wegmarke läuft ab. Gibt zurück, wie
## schnell die Welt in diesem Frame läuft (1 = normal).
func advance_waypoint(delta_ms: float) -> float:
	return _waypoints.advance(delta_ms) if _waypoints != null else 1.0


## Wartet ein Level-up oder eine Wegmarke auf ihre Wahl?
func is_waiting() -> bool:
	return not _offered.is_empty() or (_waypoints != null and _waypoints.is_choosing())


## Bietet das nächste gestaute Level-up an: Eines ohne verfügbare Optionen verfällt. Ist auf dem
## Level eine Wegmarke fällig, kommt erst sie (auch über ein übersprungenes Level hinweg). Gibt
## zurück, ob jetzt eine Auswahl wartet (oder die Zeitlupe davor läuft).
func offer_next() -> bool:
	var leveling := _run.get_leveling()
	while leveling.has_pending_level_up():
		if _waypoints != null and _waypoints.open_due(leveling.get_offered_level() + 1):
			return true
		leveling.take_pending_level_up()
		var choices := _build_choices()
		if choices.is_empty():
			continue
		_present(choices)
		return true
	return false


## Die Wahl eines Upgrades: Sie gilt ab sofort; wartet ein weiteres Level-up, wird es gleich
## angeboten, sonst geht der Lauf weiter.
func choose(option_id: String) -> void:
	if _offered.is_empty():
		return
	var chosen_option := _find_run_option(option_id)
	if chosen_option == null:
		push_error("%s: Level-up-Wahl %s" % [ErrorCodes.UPGRADE_UNKNOWN, option_id])
		return
	_offered = []
	_apply_option.call(chosen_option)
	_overlay.hide_choices()
	_set_paused.call(false)
	if not offer_next():
		resumed.emit()


## Der Spieler würfelt die Karten des offenen Level-ups neu; ohne Versuche bleibt alles.
func reroll() -> void:
	if _offered.is_empty():
		return
	var choices := _build_choices(true)
	if not choices.is_empty():
		_present(choices)


## Der Spieler verbannt diese Karte (PRD_Verbrauchsgueter_Verbannen 5): Nur sie wird ersetzt; ohne
## übrige Verbannung bleibt alles. Bleibt gar keine Karte, verfällt das Level-up wie eins ohne
## Optionen.
func banish(option_id: String) -> void:
	var index := -1
	for offered_index in _offered.size():
		if _offered[offered_index].id == option_id:
			index = offered_index
	var replaced := UpgradeRoller.replace_card(
		_offered,
		index,
		_run.get_leveling().get_upgrades(),
		_filter_options(),
		_content.upgrade_pool,
		_rng
	)
	if replaced == _offered:
		return
	if not replaced.is_empty():
		_present(replaced)
		return
	_offered = []
	_overlay.hide_choices()
	_set_paused.call(false)
	if not offer_next():
		resumed.emit()


## Der Spieler lehnt die angebotene Wandlung oder Entwicklung ab (PRD Fähigkeiten-Wandlung 3.2,
## PRD Karten 9.3): endgültig, dasselbe Level-up wird normal gezogen. Ist nichts ziehbar, verfällt
## es wie eins ohne Optionen.
func decline() -> void:
	if not UpgradeRoller.is_decision_offer(_offered):
		return
	var choices := UpgradeRoller.decline_offer(
		_run.get_leveling().get_upgrades(), _filter_options(), _content.upgrade_pool, _rng
	)
	if not choices.is_empty():
		_present(choices)
		return
	_offered = []
	_overlay.hide_choices()
	_set_paused.call(false)
	if not offer_next():
		resumed.emit()


func _on_waypoint_closed() -> void:
	if not offer_next():
		resumed.emit()


## Dev-Panel: ein Upgrade direkt geben, ohne Ziehung, aber nie über die Maximalstufe.
## Dev-Schalter „Level setzen“ (nur im Debug-Build): springt auf `level` (ohne die Wahlen
## dazwischen) und bietet dessen Level-up an; fällige Wegmarken kommen davor. Ein niedrigeres Level
## oder eine offene Wahl ändert nichts.
func set_level_for_dev(level: int) -> void:
	var leveling := _run.get_leveling()
	if not _is_debug_build or level <= leveling.get_level() or is_waiting():
		return
	leveling.skip_to_level(level - 1)
	leveling.add_start_level_ups(1)
	offer_next()


## Dev-Schalter „Zauberrang +1“ (nur im Debug-Build): Das nächste Level-up sieht den höheren Rang.
func raise_spell_rank_for_dev() -> void:
	if _is_debug_build:
		_run.get_leveling().get_upgrades().evolutions.extra_spell_rank += 1


## Dev-Schalter „Alle Wegmarken freischalten“ (nur im Debug-Build).
func unlock_waypoints_for_dev() -> void:
	if _is_debug_build and _waypoints != null:
		_waypoints.unlock_all_for_dev()


func give_dev(option_id: String) -> void:
	var option := _find_run_option(option_id)
	if not _is_debug_build or option == null:
		return
	if _run.get_leveling().get_upgrades().is_maxed(option_id):
		return
	_apply_option.call(option)


## Zeigt diese Karten im Overlay (beim ersten Würfeln und nach dem Neu-Würfeln).
func _present(choices: Array[AbilityUpgradeOption]) -> void:
	_offered = choices
	var should_pause := _content.dungeon_config.pause_on_level_up
	_set_paused.call(should_pause)
	_overlay.show_run_choices(choices, _run.get_leveling(), should_pause, _get_run_options())
	offered.emit(choices)


func _build_choices(is_reroll: bool = false) -> Array[AbilityUpgradeOption]:
	return _run.get_leveling().roll_level_up(
		_filter_options(), _content.upgrade_pool, _rng, is_reroll
	)


func _filter_options() -> Array[AbilityUpgradeOption]:
	return LevelUpChoices.filter_for_run(
		_get_run_options(),
		_content.dev_config.get_disabled_ability_ids(_is_debug_build),
		GameState.get_chosen_mastery_node_ids(),
		only_legendary
	)


## Die Karten des Laufs mit den Namen seines Elements (PRD Karten, Builds und Entwicklungen 4.4).
func _get_run_options() -> Array[AbilityUpgradeOption]:
	if _run_options.is_empty():
		_run_options = CardLabels.resolve_all(
			_content.abilities.upgrades,
			_content.abilities,
			_run.get_leveling().get_upgrades().build.get_start_element()
		)
	return _run_options


## Die Karte des Laufs mit dieser ID (mit dem Namen des Elements), oder `null`.
func _find_run_option(option_id: String) -> AbilityUpgradeOption:
	for option in _get_run_options():
		if option.id == option_id:
			return option
	return null
