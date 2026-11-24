class_name BulkTransferPlan
extends Outcome
## Erfolg einer Übergabe vieler Stapel auf einmal (Schmelzofen: "Alles Erz einfüllen", "Ausgabe →
## Lager"). Der Besitz danach und wie viele Stück mitgegangen sind. Der Besitz im Eingang bleibt
## unverändert; wer den Plan ausführt, ersetzt seinen Zustand durch `holdings` und speichert.

## Der Besitz nach der Übergabe.
var holdings: ItemHoldings
## Wie viele Stück insgesamt mitgegangen sind (mindestens 1).
var moved_count: int
## Wie viele Stück keinen Platz fanden und liegen geblieben sind (nur wo der Aufrufer es zählt).
var leftover_count: int = 0


func _init() -> void:
	super(true, "", "")


static func create(new_holdings: ItemHoldings, moved: int, leftover: int = 0) -> BulkTransferPlan:
	assert(new_holdings != null, "Ein Plan braucht den Besitz nach der Übergabe.")
	assert(moved >= 1, "Eine Übergabe bewegt mindestens ein Stück: %d" % moved)
	var plan := BulkTransferPlan.new()
	plan.holdings = new_holdings
	plan.moved_count = moved
	plan.leftover_count = leftover
	return plan
