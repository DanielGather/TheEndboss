class_name BossHook
extends RefCounted
## Der Anschluss für den Boss eines Dungeons im Lauf (PRD_Dungeon_Skalierung 10, Schritt 13): ob es
## Zeit für ihn ist, ob er schon angefordert wurde, ob er besiegt ist und ob der Director deshalb
## ruht. Der Boss selbst (Verhalten, Werte) folgt in einem eigenen PRD; hier steht nur der Zustand,
## den die Welt abfragt und das Boss-Framework meldet. Zustand eines Laufs, nie im Spielstand.

var _boss: DungeonBossDef
var _is_spawned: bool = false
var _is_killed: bool = false


## Der Anschluss für diesen Boss (`null` = der Dungeon hat keinen).
static func create(boss: DungeonBossDef) -> BossHook:
	var hook := BossHook.new()
	hook._boss = boss
	return hook


## Wahr genau einmal: sobald die Laufzeit des Bosses erreicht ist. Der Aufrufer fordert ihn dann an.
func claim_if_due(elapsed_seconds: float) -> bool:
	if _boss == null or _is_spawned or elapsed_seconds < _boss.spawn_at_sec:
		return false
	_is_spawned = true
	return true


## Der Boss ist besiegt (das meldet das Boss-Framework). Gilt nur, wenn er angefordert wurde.
func report_killed() -> void:
	if _is_spawned:
		_is_killed = true


## Ist der Boss besiegt? Das erfüllt die Endbedingung `BossKilledEndCondition`.
func is_killed() -> bool:
	return _is_killed


## Läuft der Kampf gegen den Boss (angefordert und nicht besiegt)? Dann erscheint kein
## Schatz-Goblin.
func is_fighting() -> bool:
	return _is_spawned and not _is_killed


## Ruht der Director, weil der Boss lebt und der Dungeon es so will?
func is_director_paused() -> bool:
	return _boss != null and _boss.stop_director_during_boss and _is_spawned and not _is_killed
