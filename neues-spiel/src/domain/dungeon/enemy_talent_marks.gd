class_name EnemyTalentMarks
extends RefCounted
## Was Feuerball-Talente an einem Gegner hinterlassen: Ascheschleier (weniger Schaden, solange er
## versengt ist), Gegenwind (langsamer nach einem Stoß) und Brennpunkt (mehr Schaden je Treffer).
## Zustand eines Laufs.

## Ascheschleier: so viel Prozent weniger Schaden macht er, solange er versengt ist.
var ash_veil_percent: float = 0.0
## Gegenwind: wie lange er noch langsamer ist (ms) und wie viel Prozent.
var slow_remaining_ms: float = 0.0
var slow_percent: float = 0.0
## Brennpunkt: der Zuschlag auf den nächsten Treffer (Prozent) und wann er verfällt (ms).
var focus_percent: float = 0.0
var focus_remaining_ms: float = 0.0


## Lässt die Zustände ablaufen (das gedeckelte Delta in Millisekunden).
func advance(delta_ms: float) -> void:
	slow_remaining_ms = maxf(0.0, slow_remaining_ms - delta_ms)
	focus_remaining_ms = maxf(0.0, focus_remaining_ms - delta_ms)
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
