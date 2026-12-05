class_name EnemyTalentMarks
extends RefCounted
## Was Feuerball-Talente an einem Gegner hinterlassen: Ascheschleier (weniger Schaden, solange er
## versengt ist), Gegenwind (langsamer nach einem Stoß) und Brennpunkt (mehr Schaden je Treffer).
## Dazu die Pulsschlag-Talente: Nachdruck (langsamer, dieselbe Verlangsamung wie Gegenwind, die
## stärkere gilt) und Schwarzes Loch (festgehalten, mehr Schaden). Dazu die Frostlanzen-Talente
## Eisnagel (festgehalten, mit Sperre) und Glaseis (von der Lanze eingefroren). Dazu die
## Runenminen-Talente Fesselrune (festgehalten, Elite kürzer), Pechfalle (langsamer) und Lockrune
## (Laufziel). Zustand eines Laufs.

## Ascheschleier: so viel Prozent weniger Schaden macht er, solange er versengt ist.
var ash_veil_percent: float = 0.0
## Gegenwind: wie lange er noch langsamer ist (ms) und wie viel Prozent.
var slow_remaining_ms: float = 0.0
var slow_percent: float = 0.0
## Brennpunkt: der Zuschlag auf den nächsten Treffer (Prozent) und wann er verfällt (ms).
var focus_percent: float = 0.0
var focus_remaining_ms: float = 0.0
## Schwarzes Loch: so lange ist er noch festgehalten (ms; er läuft nicht, greift aber an).
var hold_remaining_ms: float = 0.0
## Eisnagel (Frostlanze): so lange hält ihn kein weiterer Nagel fest (ms).
var nail_lockout_ms: float = 0.0
## Glaseis (Frostlanze): die Lanze, die ihn eingefroren hat, und die wievielte Einfrierung es war
## (`EnemyChill.freeze_count`); `null` = keine.
var glass_ice: FrostLanceMark = null
var glass_ice_freeze: int = 0
## Lockrune (Runenmine): wohin er statt zur Figur läuft und wie lange noch (ms).
var lure_target: Vector2 = Vector2.ZERO
var lure_remaining_ms: float = 0.0


## Lässt die Zustände ablaufen (das gedeckelte Delta in Millisekunden).
func advance(delta_ms: float) -> void:
	slow_remaining_ms = maxf(0.0, slow_remaining_ms - delta_ms)
	focus_remaining_ms = maxf(0.0, focus_remaining_ms - delta_ms)
	hold_remaining_ms = maxf(0.0, hold_remaining_ms - delta_ms)
	nail_lockout_ms = maxf(0.0, nail_lockout_ms - delta_ms)
	lure_remaining_ms = maxf(0.0, lure_remaining_ms - delta_ms)
	if focus_remaining_ms <= 0.0:
		focus_percent = 0.0


## Ein Treffer mit diesen Talenten hat gesessen (nach seinem Schaden).
func on_hit(talents: FireballTalents) -> void:
	if talents.ash_veil != null:
		ash_veil_percent = talents.ash_veil.damage_reduction_percent
	if talents.focus != null:
		focus_percent = minf(
			focus_percent + talents.focus.percent_per_hit, talents.focus.max_percent
		)
		focus_remaining_ms = talents.focus.reset_ms


## Ein Treffer mit diesen Talenten hat ihn wirklich weggestoßen.
func on_pushed(talents: FireballTalents) -> void:
	if talents.headwind == null:
		return
	slow_percent = talents.headwind.slow_percent
	slow_remaining_ms = talents.headwind.duration_ms


## Ein Treffer des Pulsschlags oder der Runenmine hat gesessen (auch ohne Schaden): Nachdruck und
## Pechfalle verlangsamen (eine stärkere, noch laufende Verlangsamung bleibt), das Schwarze Loch und
## die Fesselrune halten fest (`is_elite`: ein Elite so lange wie `elite_hold_ms`), die Lockrune
## gibt ein Laufziel.
func on_pulse_hit(hit: AbilityHit, is_elite: bool = false) -> void:
	if hit.slow_ms > 0.0 and (slow_remaining_ms <= 0.0 or hit.slow_percent >= slow_percent):
		slow_percent = hit.slow_percent
		slow_remaining_ms = maxf(slow_remaining_ms, hit.slow_ms)
	var hold_ms := hit.elite_hold_ms if is_elite and hit.elite_hold_ms >= 0.0 else hit.hold_ms
	hold_remaining_ms = maxf(hold_remaining_ms, hold_ms)
	if hit.lure_ms > 0.0:
		lure_target = hit.lure_to
		lure_remaining_ms = hit.lure_ms


## Eisnagel: hält ihn `hold_ms` fest, wenn kein Nagel der letzten `lockout_ms` ihn hielt.
func nail(hold_ms: float, lockout_ms: float) -> void:
	if hold_ms <= 0.0 or nail_lockout_ms > 0.0:
		return
	hold_remaining_ms = maxf(hold_remaining_ms, hold_ms)
	nail_lockout_ms = lockout_ms


func is_held() -> bool:
	return hold_remaining_ms > 0.0


## Lockt ihn gerade eine Mine (Lockrune)?
func is_lured() -> bool:
	return lure_remaining_ms > 0.0


## Faktor auf einen Treffer mit diesem Zuschlag an Festgehaltenen (Schwarzes Loch Stufe 2).
func get_held_factor(bonus_percent: float) -> float:
	return 1.0 + bonus_percent / 100.0 if is_held() else 1.0


## Faktor auf einen Treffer mit diesen Talenten (Brennpunkt).
func get_focus_factor(talents: FireballTalents) -> float:
	if talents == null or talents.focus == null:
		return 1.0
	return 1.0 + focus_percent / 100.0


## Faktor auf sein Tempo (Gegenwind).
func get_speed_factor() -> float:
	return 1.0 - slow_percent / 100.0 if slow_remaining_ms > 0.0 else 1.0


## Faktor auf den Schaden, den er macht (Ascheschleier, nur versengt).
func get_damage_factor(is_scorched: bool) -> float:
	return 1.0 - ash_veil_percent / 100.0 if is_scorched else 1.0
