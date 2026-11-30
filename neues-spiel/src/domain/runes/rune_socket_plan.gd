class_name RuneSocketPlan
extends Outcome
## Erfolg von `RuneSocketing.plan_insert` und `plan_remove`: Besitz und Runen der Stäbe danach.

## Der Besitz danach (die Rune hat das Lager verlassen oder ist dorthin zurückgekehrt).
var holdings: ItemHoldings
## Die Runen aller Stäbe danach.
var staff_runes: StaffRunes


func _init() -> void:
	super(true, "", "")


static func create(holdings_after: ItemHoldings, staff_runes_after: StaffRunes) -> RuneSocketPlan:
	var plan := RuneSocketPlan.new()
	plan.holdings = holdings_after
	plan.staff_runes = staff_runes_after
	return plan
