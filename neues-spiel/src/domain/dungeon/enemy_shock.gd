class_name EnemyShock
extends RefCounted
## Der Schock eines Gegners (PRD Elemente und Zustände 6.4): Ein Blitz-Treffer schockt ihn eine Zeit
## lang, ein neuer frischt die Zeit auf. Kritische Treffer jedes Elements auf einen geschockten
## Gegner machen mehr Schaden; der Treffer, der den Schock auflegt, noch nicht (er wirkt erst nach
## dem Schaden). Es gilt der stärkere Zuschlag. Zustand eines Laufs.

## Wie lange er noch geschockt ist (ms); 0 = nicht geschockt.
var remaining_ms: float = 0.0
## So viel Prozent mehr Schaden machen Krits auf ihn, solange er geschockt ist.
var crit_damage_bonus_percent: float = 0.0
## Farbton des geschockten Gegners.
var tint: Color = Color.WHITE
## Wie viele Krits ihn im Schock getroffen haben (zählt nur hoch): Daran sieht die Ansicht einen
## neuen Krit auf geschockt und zeigt den Blitzeinschlag (Etappe 7a).
var crits_taken: int = 0


func is_shocked() -> bool:
	return remaining_ms > 0.0


## Schockt ihn (`status` sagt, wie lange und wie stark).
func apply(status: StatusParams) -> void:
	if not is_shocked():
		crit_damage_bonus_percent = 0.0
	var duration_ms := (
		status.rules.shock_duration_ms * status.duration_factor + status.shock_bonus_ms
	)
	remaining_ms = maxf(remaining_ms, duration_ms)
	crit_damage_bonus_percent = maxf(
		crit_damage_bonus_percent, status.shock_crit_damage_bonus_percent
	)
	tint = status.rules.shock_tint


## Faktor auf einen Treffer an ihm: ein Krit, solange er geschockt ist, mehr, sonst 1.
func get_crit_damage_factor(is_crit: bool) -> float:
	if not is_crit or not is_shocked():
		return 1.0
	return 1.0 + crit_damage_bonus_percent / 100.0


## Lässt den Schock ablaufen (das gedeckelte Delta in Millisekunden).
func advance(delta_ms: float) -> void:
	remaining_ms = maxf(0.0, remaining_ms - delta_ms)
