# gdlint: disable=max-public-methods
# Ein Zähler und ein Getter je Zahl des Laufs (Zeit, Kills, Kills je Fähigkeit, Schaden, Beute,
# Gold der Gold-Kugeln).
class_name DungeonRun
extends RefCounted
## Der Zustand eines Dungeon-Laufs (die Felder `elapsedSeconds`, `kills`, `damageDealt`, `level`,
## `xp`, `pendingLevelUps`, `collectedLoot`, `chosenUpgradeIds`, `deathDelayRemainingMs` und `ended`
## mit `gainXp`, `checkEndCondition`, `beginDeath`, `updateDeathSequence`, `forfeit` und `finish` in
## DungeonWorld.ts und AbilityController.ts in TheIdle), nach dem Muster von `BossEncounter`: Die
## Szene meldet, was geschieht, der Lauf entscheidet und zählt (Regel 5).
##
## Phasen: bereit → (`start`) läuft → (Tod der Figur) stirbt → beendet, oder läuft → (Endbedingung
## oder Aufgeben) beendet. "Bereit" ist der Start-Bildschirm (`DungeonStartScreen` der Referenz):
## Es vergeht keine Zeit, nichts endet. Ab dem Tod läuft die Zeit nicht mehr, keine Endbedingung
## zählt und Aufgeben geht nicht mehr; nach der Verzögerung ist der Lauf beendet, und genau ein
## Aufruf meldet es. Das Ergebnis gibt `take_result` genau einmal heraus: Darauf bucht die Szene,
## ohne eigenen Merker (wie `BossEncounter.advance`). EXP, Level-ups und Upgrades führt
## `RunLeveling`.
## Zustand eines Laufs; der Spielstand ändert sich erst mit dem Ergebnis (`take_result`).

enum Phase { READY, RUNNING, DYING, ENDED }

## Wie der Lauf ausging (`DungeonRunOutcome`); `NONE`, solange er nicht beendet ist.
enum Ending { NONE, COMPLETED, DIED }


## Ein Krit eines Zaubers mit Goldader (PRD Barriere/Schwarzglut/Verderben 6.5): wo und mit welcher
## Chance eine Gold-Kugel fallen kann. Gewürfelt wird in der Beute (`DungeonRunLoot`, eigener
## Zufall).
class GoldRoll:
	var position: Vector2
	var chance: float


## Das Damage-Meter dieses Laufs (PRD Damage-Meter): setzt die Welt beim Start, der
## `DungeonHitApplier` bucht hinein. `null` = es wird nicht gezählt (Simulation, Tests). Nur
## Statistik, nicht gespeichert.
var damage_meter: DamageMeterTally = null

var _dungeon: DungeonDef
var _death_delay_ms: float
var _phase: Phase = Phase.READY
var _ending: Ending = Ending.NONE
var _death_delay_remaining_ms: float = 0.0
var _elapsed_ms: float = 0.0
var _leveling: RunLeveling
var _kills: int = 0
var _kills_by_ability: Dictionary[StringName, int] = {}
## Kills an Geschockten und Eingefrorenen und kritische Treffer (Meilensteine).
var _shocked_kills: int = 0
var _frozen_kills: int = 0
var _crit_hits: int = 0
## Die eingesammelte Ausrüstung, jedes Stück für sich.
var _gear: Array[GearDrop] = []
var _damage_dealt: float = 0.0
var _loot: Dictionary[String, int] = {}
var _is_result_taken: bool = false
var _gold_rolls: Array[GoldRoll] = []
var _orb_gold: int = 0


## Ein Lauf, bereit zum Start, in diesem Dungeon. `death_delay_ms` ist die Wartezeit zwischen dem
## Tod der Figur und dem Ende (`death_result_delay_ms` der `WizardSpriteConfig`).
static func create(config: DungeonConfig, dungeon: DungeonDef, death_delay_ms: float) -> DungeonRun:
	var run := DungeonRun.new()
	run._dungeon = dungeon
	run._death_delay_ms = death_delay_ms
	run._leveling = RunLeveling.create(config)
	return run


## Beginnt den Lauf (`startRun` der Referenz, Knopf "Dungeon betreten"). Gibt zurück, ob es galt:
## nur ein bereiter Lauf beginnt.
func start() -> bool:
	if _phase != Phase.READY:
		return false
	_phase = Phase.RUNNING
	return true


func get_phase() -> Phase:
	return _phase


func get_ending() -> Ending:
	return _ending


func is_running() -> bool:
	return _phase == Phase.RUNNING


## Lässt Laufzeit vergehen (das gedeckelte Delta in Millisekunden); nur solange der Lauf läuft.
func advance_time(delta_ms: float) -> void:
	if is_running():
		_elapsed_ms += delta_ms


func get_elapsed_seconds() -> float:
	return _elapsed_ms / 1000.0


## Die 1-basierte Nummer der zuletzt begonnenen Welle (`CurrentWave`).
func get_wave_number() -> int:
	return CurrentWave.get_number(_dungeon.scripted_waves, get_elapsed_seconds())


## EXP, Level-ups und gewählte Upgrades dieses Laufs.
func get_leveling() -> RunLeveling:
	return _leveling


func record_kills(count: int) -> void:
	_kills += count


## Die Gestorbenen eines Schritts: Jeder zählt in der Summe, einer mit zuordenbarer Quelle auch für
## seine Fähigkeit (PRD Feuerball-Talentbaum 4.1).
func record_deaths(deaths: Array[EnemyDeath]) -> void:
	record_kills(deaths.size())
	for death in deaths:
		_shocked_kills += 1 if death.was_shocked else 0
		_frozen_kills += 1 if death.was_frozen else 0
		if death.source_ability_id.is_empty():
			continue
		_kills_by_ability[death.source_ability_id] = (
			_kills_by_ability.get(death.source_ability_id, 0) + 1
		)


func get_kills() -> int:
	return _kills


## Die Kills je Fähigkeit (eine Kopie); Kills ohne zuordenbare Quelle fehlen.
func get_kills_by_ability() -> Dictionary[StringName, int]:
	return _kills_by_ability.duplicate()


## Ein kritischer Treffer (Meilenstein „Kritischer Fokus“).
func record_crit() -> void:
	_crit_hits += 1


## Schaden aller Fähigkeiten (die volle Zahl, auch über das Leben des Ziels hinaus).
func add_damage_dealt(amount: float) -> void:
	_damage_dealt += amount


func get_damage_dealt() -> float:
	return _damage_dealt


## Ein eingesammeltes Item (`collectedLoot`).
func collect_loot(item_id: String, quantity: int) -> void:
	_loot[item_id] = _loot.get(item_id, 0) + quantity


## Die eingesammelte Beute (eine Kopie).
func get_loot() -> Dictionary[String, int]:
	return _loot.duplicate()


## Ein eingesammeltes Stück Ausrüstung (PRD Item-Affixe 4.6); jedes zählt für sich.
func collect_gear(gear_drop: GearDrop) -> void:
	_gear.append(gear_drop)


## Die eingesammelte Ausrüstung (eine Kopie).
func get_gear() -> Array[GearDrop]:
	return _gear.duplicate()


## Prüft die Endbedingung (`checkEndCondition`): Ist sie erfüllt, ist der Lauf geschafft. Nur ein
## laufender Lauf kann so enden; gibt zurück, ob er jetzt geendet hat.
func check_end(alive_enemy_count: int, boss_killed: bool = false) -> bool:
	if not is_running():
		return false
	if not _dungeon.end_condition.is_met(get_elapsed_seconds(), alive_enemy_count, boss_killed):
		return false
	_end(Ending.COMPLETED)
	return true


## Die Figur hat 0 Leben (`beginDeath`): Der Lauf stirbt und endet nach der Verzögerung, ohne
## Verzögerung sofort. Gibt zurück, ob die Meldung gilt (nur ein laufender Lauf stirbt).
func report_death() -> bool:
	if not is_running():
		return false
	_phase = Phase.DYING
	_death_delay_remaining_ms = _death_delay_ms
	if _death_delay_remaining_ms <= 0.0:
		_end(Ending.DIED)
	return true


## Lässt die Todesverzögerung laufen (`updateDeathSequence`); genau der Aufruf, mit dem sie abläuft,
## gibt `true` zurück.
func advance_death(delta_ms: float) -> bool:
	if _phase != Phase.DYING:
		return false
	_death_delay_remaining_ms -= delta_ms
	if _death_delay_remaining_ms > 0.0:
		return false
	_end(Ending.DIED)
	return true


## Aufgeben (`forfeit`): Der Lauf endet sofort wie mit dem Tod der Figur. Gibt zurück, ob es galt:
## nur ein laufender Lauf; nach dem Tod endet er mit der Verzögerung, nicht noch einmal.
func forfeit() -> bool:
	if not is_running():
		return false
	_end(Ending.DIED)
	return true


## Goldader: Ein Krit an `roll_position` kann mit `chance` (0 bis 1) eine Gold-Kugel fallen lassen.
func queue_gold_roll(roll_position: Vector2, chance: float) -> void:
	var roll := GoldRoll.new()
	roll.position = roll_position
	roll.chance = chance
	_gold_rolls.append(roll)


## Die vorgemerkten Würfe der Goldader; danach ist die Liste leer.
func take_gold_rolls() -> Array[GoldRoll]:
	var rolls := _gold_rolls
	_gold_rolls = []
	return rolls


## Gold aus eingesammelten Gold-Kugeln (gebucht am Ende des Laufs, auch nach dem Tod).
func add_orb_gold(amount: int) -> void:
	_orb_gold += amount


func get_orb_gold() -> int:
	return _orb_gold


## Das Ergebnis mit den Zahlen dieses Laufs.
func build_result() -> DungeonRunResult:
	var result := DungeonRunResult.create(
		_ending,
		get_elapsed_seconds(),
		_leveling.get_level(),
		_kills,
		_damage_dealt,
		get_loot(),
		get_kills_by_ability()
	)
	result.orb_gold = _orb_gold
	result.gear = get_gear()
	result.milestones = _build_milestones()
	return result


func _build_milestones() -> MilestoneStats:
	var upgrades := _leveling.get_upgrades()
	var maxed_runs: Dictionary[String, int] = {}
	for option_id in upgrades.get_pick_counts():
		if upgrades.is_maxed(option_id):
			maxed_runs[option_id] = 1
	var start_source := DungeonAbility.get_source_id(upgrades.build.get_start_ability_id())
	var spell_runs: Dictionary[String, int] = {String(start_source): 1}
	return MilestoneStats.create(
		_shocked_kills,
		_frozen_kills,
		_crit_hits,
		upgrades.waypoints.get_pick_counts(),
		spell_runs,
		maxed_runs
	)


## Das Ergebnis zum Buchen, genau einmal: `null`, solange der Lauf nicht beendet ist oder wenn es
## schon genommen wurde.
func take_result() -> DungeonRunResult:
	if _phase != Phase.ENDED or _is_result_taken:
		return null
	_is_result_taken = true
	return build_result()


func _end(ending: Ending) -> void:
	_phase = Phase.ENDED
	_ending = ending
