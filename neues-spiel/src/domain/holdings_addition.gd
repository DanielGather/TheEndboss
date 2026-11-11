class_name HoldingsAddition
extends Outcome
## Erfolg von `ItemHoldings.add_equipment_to_storage`: der Bestand mit dem neuen Stück im Lager.
## Ein Fehlschlag ist ein einfaches `Outcome.failure()`.

## Der Bestand nach dem Ablegen.
var holdings: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(new_holdings: ItemHoldings) -> HoldingsAddition:
	assert(new_holdings != null, "Eine Ablage braucht den neuen Bestand.")
	var addition := HoldingsAddition.new()
	addition.holdings = new_holdings
	return addition
