class_name PlayerDebuffs
extends RefCounted
## Die aktiven Heilungsreduktionen der Figur im Lauf (`player_debuffs.gd` in PRD
## Fähigkeiten-Upgrades 10.3): welche, wie lange noch. Gleiche `stack_id` stapelt sich nicht: Es
## gilt die stärkste; ein erneuter Treffer setzt die Dauer zurück (`refresh_on_hit`), er addiert sie
## nie.
## Zustand eines Laufs, nie im Spielstand. `PlayerVitals` hält sie und fragt sie bei jeder Heilung.

## Höchste wirksame Reduktion (Geisterschild, PRD_Relikte_Katalog 7.3); 1,0 = keine Grenze.
var max_reduction: float = 1.0
var _active: Array[ActiveDebuff] = []
var _has_shown_hint: bool = false


## Eine Reduktion trifft die Figur. Dieselbe Art (`stack_id`): die stärkere bleibt, ihre Dauer wird
## auf den Wert der neuen zurückgesetzt (wenn `refresh_on_hit`). Gibt zurück, ob dies der erste
## Treffer des Laufs ist, der einen Hinweis verdient (`show_first_hit_hint`).
func apply(def: HealingReductionDef) -> bool:
	var existing := _find(def.stack_id)
	if existing == null:
		_active.append(ActiveDebuff.create(def))
	elif def.reduction > existing.def.reduction:
		existing.replace_with(def)
	elif def.refresh_on_hit:
		existing.refresh()
	var shows_hint := def.show_first_hit_hint and not _has_shown_hint
	_has_shown_hint = _has_shown_hint or def.show_first_hit_hint
	return shows_hint


## Lässt die Zeit vergehen (das Delta in Millisekunden); Abgelaufenes verschwindet.
func tick(delta_ms: float) -> void:
	var remaining: Array[ActiveDebuff] = []
	for debuff in _active:
		debuff.remaining_ms -= delta_ms
		if debuff.remaining_ms > 0.0:
			remaining.append(debuff)
	_active = remaining


## Die Stärken aller aktiven Reduktionen (für `HealingCalc.apply`).
func get_active_reductions() -> Array[float]:
	var reductions: Array[float] = []
	for debuff in _active:
		reductions.append(minf(debuff.def.reduction, max_reduction))
	return reductions


## Ist eine Reduktion aktiv?
func has_active() -> bool:
	return not _active.is_empty()


## Die stärkste aktive Reduktion für die Anzeige (HUD), oder `null`.
func get_strongest() -> ActiveDebuff:
	var strongest: ActiveDebuff = null
	for debuff in _active:
		if strongest == null or debuff.def.reduction > strongest.def.reduction:
			strongest = debuff
	return strongest


## Entfernt alles (Phönix-Wiederbelebung, Laufende).
func clear() -> void:
	_active.clear()


func _find(stack_id: StringName) -> ActiveDebuff:
	for debuff in _active:
		if debuff.def.stack_id == stack_id:
			return debuff
	return null
