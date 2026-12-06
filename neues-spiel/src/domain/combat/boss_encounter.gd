class_name BossEncounter
extends RefCounted
## Der Ablauf eines Boss-Kampfes als Zustandsfolge (`ended`, `finish`, `beginDefeat`,
## `updateDefeatSequence` und `defeatDelayRemainingMs` in BossGame.ts und `ArenaPhase` in
## BossArenaScreen.tsx in TheIdle, Regel 5): bereit (`READY`), läuft (`RUNNING`), entschieden durch
## Sieg (`VICTORY`) oder Niederlage (`DEFEAT`), Ergebnis (`RESULT`). Die Domain entscheidet, die
## Szene (`BossArena`) führt aus: Sie meldet, was im Kampf geschehen ist (`report_victory`: der Boss
## hat 0 Leben, `report_defeat`: die Spielfigur hat 0 Leben), spielt die Animationen und zeigt den
## Ergebnis-Bildschirm.
##
## Mit der Entscheidung ist der Kampf vorbei (keine Eingabe, kein Schaden mehr, in der Referenz
## wie hier); nur die Anzeige des Ergebnisses wartet auf die Animation (Tod der Figur:
## `death.delayResultScreenMs`, Tod des Boss: Zeit für seinen `death`-Clip). Das Ergebnis erreicht
## der Kampf nur über `advance`, und `advance` meldet es genau einmal: Darauf bucht die Szene das
## Ergebnis (`GameState.record_boss_result`, `record_combat_totals`). Eine einmal getroffene
## Entscheidung gilt (die erste gewinnt).
##
## Das Objekt hat Zustand und wird verändert; es gehört dem Lauf und nie dem Spielstand (ein Absturz
## mitten im Kampf lässt den Spielstand, wie er vor dem Kampf war).

enum Phase { READY, RUNNING, VICTORY, DEFEAT, RESULT }

## Wie der Kampf ausgegangen ist; `NONE`, solange er nicht entschieden ist.
enum Ending { NONE, VICTORY, DEFEAT }

## Wurde in diesem Kampf gesprungen (Debug-Build)? Dann wird er nicht gebucht.
var used_debug_jump: bool = false
## Das Damage-Meter dieses Kampfs (PRD Damage-Meter A4, wie `DungeonRun.damage_meter`): Die Arena
## legt es beim Start an, der `BossDamageRecorder` bucht hinein; seine Laufzeit ist die reine
## Kampfdauer (`get_fight_time_ms`). `null` = es wird nicht gezählt. Nur Statistik, nie im
## Spielstand.
var damage_meter: DamageMeterTally = null

var _phase: Phase = Phase.READY
var _ending: Ending = Ending.NONE
var _victory_delay_ms: float
var _defeat_delay_ms: float
var _result_delay_remaining_ms: float = 0.0
var _fight_time_ms: float = 0.0


## Ein bereiter Kampf. Die Verzögerungen sind die Zeit zwischen der Entscheidung und dem
## Ergebnis-Bildschirm (Millisekunden, aus den Configs).
static func create(victory_delay_ms: float, defeat_delay_ms: float) -> BossEncounter:
	assert(
		is_finite(victory_delay_ms) and victory_delay_ms >= 0.0,
		"Die Verzögerung nach dem Sieg ist endlich und nie negativ: %f" % victory_delay_ms
	)
	assert(
		is_finite(defeat_delay_ms) and defeat_delay_ms >= 0.0,
		"Die Verzögerung nach der Niederlage ist endlich und nie negativ: %f" % defeat_delay_ms
	)
	var encounter := BossEncounter.new()
	encounter._victory_delay_ms = victory_delay_ms
	encounter._defeat_delay_ms = defeat_delay_ms
	return encounter


func get_phase() -> Phase:
	return _phase


func get_ending() -> Ending:
	return _ending


## Wie lange der Ergebnis-Bildschirm noch auf die Animation wartet, in Millisekunden. Vor der
## Entscheidung und nach dem Ergebnis ist es 0.
func get_result_delay_remaining_ms() -> float:
	return _result_delay_remaining_ms


## Die reine Kampfdauer in Millisekunden: nur die Zeit in `RUNNING` (`advance_fight_time`), ohne
## Nachlauf, Ergebnis-Bildschirm und Pause.
func get_fight_time_ms() -> int:
	return roundi(_fight_time_ms)


## Zählt Kampfzeit (das gedeckelte Delta des Frames in Millisekunden). Nur ein laufender Kampf
## zählt; davor, nach der Entscheidung und im Ergebnis geschieht nichts.
func advance_fight_time(delta_ms: float) -> void:
	if _phase != Phase.RUNNING:
		return
	_fight_time_ms += delta_ms


## Der Kampf beginnt. Nur ein bereiter Kampf kann beginnen; gibt zurück, ob es geschehen ist.
func start() -> bool:
	if _phase != Phase.READY:
		return false
	_phase = Phase.RUNNING
	return true


## Der Boss hat 0 Leben: Sieg. Nur ein laufender Kampf lässt sich entscheiden; gibt zurück, ob die
## Entscheidung gilt.
func report_victory() -> bool:
	return _decide(Phase.VICTORY, Ending.VICTORY, _victory_delay_ms)


## Die Spielfigur hat 0 Leben: Niederlage. Nur ein laufender Kampf lässt sich entscheiden; gibt
## zurück, ob die Entscheidung gilt.
func report_defeat() -> bool:
	return _decide(Phase.DEFEAT, Ending.DEFEAT, _defeat_delay_ms)


## Lässt Zeit vergehen (das gedeckelte Delta des Frames in Millisekunden). Ein entschiedener Kampf
## wartet auf die Animation; läuft die Verzögerung ab, ist das Ergebnis erreicht, und genau dieser
## Aufruf gibt `true` zurück. Davor und danach geschieht nichts.
func advance(delta_ms: float) -> bool:
	var is_waiting_for_result := _phase == Phase.VICTORY or _phase == Phase.DEFEAT
	if not is_waiting_for_result:
		return false

	_result_delay_remaining_ms = maxf(0.0, _result_delay_remaining_ms - delta_ms)
	if _result_delay_remaining_ms > 0.0:
		return false
	_phase = Phase.RESULT
	return true


func _decide(decided_phase: Phase, decided_ending: Ending, delay_ms: float) -> bool:
	if _phase != Phase.RUNNING:
		return false
	_phase = decided_phase
	_ending = decided_ending
	_result_delay_remaining_ms = delay_ms
	return true
