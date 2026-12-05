class_name BossFrostGauge
extends RefCounted
## Die Frostleiste eines Bosses (PRD Elemente und Zustände 6.6): Bosse frieren nicht ein und werden
## nicht langsamer. Frost-Treffer füllen stattdessen die Leiste (0 bis 100) im Verhältnis zu seinem
## Leben; ohne Frost-Treffer sinkt sie wie die Kälte im Dungeon. Ist sie voll, ist der Boss eine
## Zeit lang spröde und nimmt mehr Schaden aus allen Quellen; danach ist sie leer und nimmt eine
## Zeit lang nichts an. Zustand eines Kampfs.

## Die volle Leiste (dieselbe Skala wie die Kälte im Dungeon).
const MAX_FROST: float = EnemyChill.MAX_CHILL

## Die Füllung, 0 bis `MAX_FROST`.
var frost: float = 0.0
## Wie lange er noch spröde ist (ms); 0 = nicht spröde.
var brittle_remaining_ms: float = 0.0
## Wie lange die Leiste nach dem Spröde-Sein noch nichts annimmt (ms).
var immunity_remaining_ms: float = 0.0
## Wie oft er schon spröde wurde und wie oft „spröde“ schon endete (Kernregeln des Frostwebers).
var brittle_count: int = 0
var brittle_end_count: int = 0

## Die Regeln (Abklingen, Dauer und Stärke von Spröde); kommen mit dem ersten Frost-Treffer.
var _rules: StatusEffectConfig = null
var _since_last_hit_ms: float = 0.0
## Wie lange er beim letzten Spröde-Werden spröde wurde (ms; Nachbrenner verlängert es).
var _brittle_full_ms: float = 0.0
## Faktor auf das Sinken der Füllung aus dem letzten Frost-Treffer (Frostweber; 1 = unverändert).
var _decay_factor: float = 1.0


func is_brittle() -> bool:
	return brittle_remaining_ms > 0.0


func is_immune() -> bool:
	return immunity_remaining_ms > 0.0


## Ein Frost-Treffer mit `hit_damage` Schaden an einem Ziel mit `max_hp` Leben (`status` sagt, wie
## schnell er füllt). Spröde und in der Sperre danach nimmt die Leiste nichts an.
func add(status: StatusParams, hit_damage: float, max_hp: float) -> void:
	if is_brittle() or is_immune() or max_hp <= 0.0 or hit_damage <= 0.0:
		return
	_rules = status.rules
	_decay_factor = status.chill_decay_factor
	_since_last_hit_ms = 0.0
	frost = minf(
		MAX_FROST, frost + hit_damage / max_hp * status.chill_buildup_factor + status.chill_flat
	)
	if frost < MAX_FROST and not is_equal_approx(frost, MAX_FROST):
		return
	frost = 0.0
	brittle_remaining_ms = (
		_rules.brittle_duration_ms * status.duration_factor + status.freeze_bonus_ms
	)
	_brittle_full_ms = brittle_remaining_ms
	brittle_count += 1


## Lässt Zeit vergehen (das gedeckelte Delta in Millisekunden): Spröde läuft ab, danach die Sperre;
## sonst sinkt die Füllung nach der Pause. Ein langes Bild zählt den Rest schon für das Nächste.
func advance(delta_ms: float) -> void:
	if _rules == null:
		return
	var rest_ms := delta_ms
	if is_brittle():
		var brittle_ms := minf(rest_ms, brittle_remaining_ms)
		brittle_remaining_ms -= brittle_ms
		rest_ms -= brittle_ms
		if is_brittle():
			return
		immunity_remaining_ms = _rules.brittle_immunity_ms
		brittle_end_count += 1
	if is_immune():
		immunity_remaining_ms = maxf(0.0, immunity_remaining_ms - rest_ms)
		return
	if frost <= 0.0:
		return
	var waited_before_ms := _since_last_hit_ms
	_since_last_hit_ms += rest_ms
	var decay_ms := _since_last_hit_ms - maxf(waited_before_ms, _rules.chill_decay_delay_ms)
	if decay_ms <= 0.0:
		return
	frost = maxf(0.0, frost - _rules.chill_decay_per_s * _decay_factor * decay_ms / 1000.0)


## Faktor auf jeden Schaden am Ziel: spröde mehr, sonst 1.
func get_damage_taken_factor() -> float:
	if not is_brittle():
		return 1.0
	return 1.0 + _rules.brittle_damage_taken_percent / 100.0


## Was die Leiste zeigt, 0 bis 1: die Füllung, spröde die Restzeit.
func get_shown_fraction() -> float:
	if is_brittle():
		return brittle_remaining_ms / _brittle_full_ms
	return frost / MAX_FROST
