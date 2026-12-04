class_name RuneCorruptionPlan
extends Outcome
## Erfolg von `RuneCorruption.plan_corrupt`: der Wurf und der Besitz danach.

## Was der Wurf ergeben hat (Ausgang, Rune, Stufe, Bonus).
var roll: RuneCorruptionRoll
## Der Besitz danach: Rune und Schwarzglut abgezogen, die verderbte Rune im Lager.
var holdings_after: ItemHoldings
## Die verderbten Runen danach (mit dem neuen Stück; beim Zerbrechen unverändert).
var corrupted_runes_after: CorruptedRunes
## Die Instanz-ID der neuen verderbten Rune; leer, wenn sie zerbrochen ist.
var instance_id: String = ""


func _init() -> void:
	super(true, "", "")


static func create(
	rolled: RuneCorruptionRoll,
	holdings: ItemHoldings,
	corrupted_after: CorruptedRunes,
	piece_instance_id: String
) -> RuneCorruptionPlan:
	var plan := RuneCorruptionPlan.new()
	plan.roll = rolled
	plan.holdings_after = holdings
	plan.corrupted_runes_after = corrupted_after
	plan.instance_id = piece_instance_id
	return plan
