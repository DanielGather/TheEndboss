class_name TransferPlan
extends Outcome
## Erfolg einer Übergabe zwischen Containern (`InventoryTransfer`): in eine Tasche hineinlegen,
## Stapel zusammenlegen, Shift + Klick. Der Besitz danach, wohin das Item kam und wie viele Stück
## mitgingen. Der Besitz im Eingang bleibt unverändert; wer den Plan ausführt, ersetzt seinen
## Zustand durch `holdings` und speichert.

## Der Besitz nach der Übergabe.
var holdings: ItemHoldings
## Der Container, in dem die Stücke jetzt (auch) liegen (`ContainerIds`).
var target_container_id: String
## Die ID des Items, das bewegt wurde.
var item_id: String
## Wie viele Stück mitgegangen sind (bei Ausrüstung 1).
var moved_count: int
## Wie viele Stück am Ursprungsort geblieben sind, weil sie nicht mehr hineinpassten (0 = alles
## ist umgezogen).
var leftover_count: int


func _init() -> void:
	super(true, "", "")


static func create(
	new_holdings: ItemHoldings,
	destination_container_id: String,
	moved_item_id: String,
	moved: int,
	leftover: int
) -> TransferPlan:
	assert(new_holdings != null, "Ein Plan braucht den Besitz nach der Übergabe.")
	assert(moved >= 1, "Eine Übergabe bewegt mindestens ein Stück: %d" % moved)
	assert(leftover >= 0, "Der Rest kann nicht negativ sein: %d" % leftover)
	var plan := TransferPlan.new()
	plan.holdings = new_holdings
	plan.target_container_id = destination_container_id
	plan.item_id = moved_item_id
	plan.moved_count = moved
	plan.leftover_count = leftover
	return plan
