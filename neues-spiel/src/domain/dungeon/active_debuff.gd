class_name ActiveDebuff
extends RefCounted
## Eine laufende Heilungsreduktion: ihre Definition und die Restzeit. Zustand eines Laufs;
## `PlayerDebuffs` verändert sie.

## Die Definition (Stärke, Dauer, Aussehen).
var def: HealingReductionDef
## Wie lange es noch wirkt, in Millisekunden.
var remaining_ms: float


static func create(debuff_def: HealingReductionDef) -> ActiveDebuff:
	var debuff := ActiveDebuff.new()
	debuff.def = debuff_def
	debuff.remaining_ms = debuff_def.duration_sec * 1000.0
	return debuff


## Die Restzeit als Anteil der Dauer, 0 bis 1 (für den ablaufenden Kreis).
func get_remaining_fraction() -> float:
	return clampf(remaining_ms / (def.duration_sec * 1000.0), 0.0, 1.0)


## Setzt die Dauer zurück (erneuter Treffer).
func refresh() -> void:
	remaining_ms = def.duration_sec * 1000.0


## Ersetzt die Definition durch eine stärkere und setzt die Dauer auf deren Wert.
func replace_with(stronger_def: HealingReductionDef) -> void:
	def = stronger_def
	remaining_ms = stronger_def.duration_sec * 1000.0
