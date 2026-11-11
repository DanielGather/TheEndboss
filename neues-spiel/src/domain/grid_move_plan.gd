class_name GridMovePlan
extends Outcome
## Erfolg von `InventoryGrid.plan_grid_move` (GridMoveResult in inventoryGrid.ts): das Verschieben
## ist gültig, dazu der Besitz, wie er danach aussieht. Der Besitz im Eingang bleibt unverändert;
## wer den Plan ausführt, ersetzt seinen Zustand durch `resulting_holdings` und speichert.

## Der Besitz nach dem Verschieben. Das verschobene Item steht am Ende seines Containers.
var resulting_holdings: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(holdings_after_move: ItemHoldings) -> GridMovePlan:
	assert(holdings_after_move != null, "Ein Plan braucht den Besitz nach dem Verschieben.")
	var plan := GridMovePlan.new()
	plan.resulting_holdings = holdings_after_move
	return plan
