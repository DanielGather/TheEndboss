class_name RunLeveling
extends RefCounted
## EXP, Level und gewählte Upgrades eines Dungeon-Laufs (`level`, `xp`, `pendingLevelUps`, `gainXp`
## und `currentLevelXpThreshold` in DungeonWorld.ts, `chosenUpgradeIds` und `getUpgradePickCounts`
## in AbilityController.ts in TheIdle). Level-ups stauen sich: Eine Gutschrift kann mehrere
## Schwellen auf einmal überspringen (mehrere Orbs zugleich), und jedes Level bekommt trotzdem seine
## eigene Auswahl. Teil von `DungeonRun`; Zustand eines Laufs, nie im Spielstand.

var _config: DungeonConfig
var _level: int = 1
var _xp: int = 0
var _pending_level_ups: int = 0
var _upgrades: RunUpgradeState = RunUpgradeState.new()


static func create(config: DungeonConfig) -> RunLeveling:
	var leveling := RunLeveling.new()
	leveling._config = config
	return leveling


func get_level() -> int:
	return _level


func get_xp() -> int:
	return _xp


## Die EXP bis zum nächsten Level auf dem aktuellen Level.
func get_xp_threshold() -> int:
	return _config.get_xp_threshold(_level)


## EXP gutschreiben (`gainXp`): Jede erreichte Schwelle hebt das Level und staut ein Level-up; der
## Rest bleibt. Gibt die Zahl der neuen Level-ups zurück.
func gain_xp(amount: int) -> int:
	_xp += amount
	var level_ups := 0
	while _xp >= get_xp_threshold():
		_xp -= get_xp_threshold()
		_level += 1
		level_ups += 1
	_pending_level_ups += level_ups
	return level_ups


## Level-ups zu Laufbeginn (Startfunke, PRD_Verbrauchsgueter_Verbannen 6): Jedes hebt das Level um 1
## und staut eine Wahl; die EXP-Kurve läuft ab dem neuen Level weiter.
func add_start_level_ups(count: int) -> void:
	_level += maxi(count, 0)
	_pending_level_ups += maxi(count, 0)


## Dev-Schalter „Level setzen“ (nur im Debug-Build, Etappe A7): springt auf dieses Level, ohne
## Wahl je Level und ohne EXP; nie zurück.
func skip_to_level(level: int) -> void:
	if level <= _level:
		return
	_level = level
	_xp = 0


## Wie viele Level-ups noch auf ihre Wahl warten.
func get_pending_level_up_count() -> int:
	return _pending_level_ups


## Das Level, zu dem das zuletzt genommene Level-up gehört: Bei gestauten Level-ups (eine große
## Gutschrift) ist es das Level vor den noch wartenden.
func get_offered_level() -> int:
	return _level - _pending_level_ups


func has_pending_level_up() -> bool:
	return _pending_level_ups > 0


## Nimmt das nächste gestaute Level-up; `false`, wenn keines wartet.
func take_pending_level_up() -> bool:
	if not has_pending_level_up():
		return false
	_pending_level_ups -= 1
	return true


## Merkt sich ein gewähltes Upgrade (dieselbe Option darf mehrfach vorkommen: Stapel). Eine
## Wegmarken-Option ist keine Karte: Sie landet in `RunWaypoints`.
func choose_upgrade(option: AbilityUpgradeOption) -> void:
	if option is WaypointOption:
		_upgrades.waypoints.choose(option as WaypointOption, _upgrades.build)
		return
	_upgrades.apply(option)


## Der Stand der Upgrades (Stufen, aktive Fähigkeiten, Pity); die Ziehung liest ihn.
func get_upgrades() -> RunUpgradeState:
	return _upgrades


## Die Karten des offenen Level-ups, neu gewürfelt (`is_reroll`) oder zum ersten Mal.
func roll_level_up(
	options: Array[AbilityUpgradeOption],
	pool: UpgradePoolConfig,
	rng: RandomNumberGenerator,
	is_reroll: bool
) -> Array[AbilityUpgradeOption]:
	_upgrades.player_level = get_offered_level()
	if is_reroll:
		return UpgradeRoller.reroll(_upgrades, options, pool, rng)
	return UpgradeRoller.roll(_upgrades, options, pool, rng)


## Alle gewählten Upgrades in der Reihenfolge der Wahl (eine Kopie).
func get_chosen_upgrade_ids() -> Array[String]:
	return _upgrades.get_chosen_ids()


## Wie oft jede Option gewählt wurde (`getUpgradePickCounts`, für `max_picks_per_run`).
func get_pick_counts() -> Dictionary[String, int]:
	return _upgrades.get_pick_counts()
