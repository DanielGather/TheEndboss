class_name ContainerInsertion
extends RefCounted
## Das Ergebnis von `ItemContainer.insert_entry`: der Container danach und wie viele Stück nicht
## mehr hineinpassten (0 = alles liegt drin).

## Der Container nach dem Einlegen.
var container: ItemContainer
## Wie viele Stück übrig sind, weil Platz oder Filter es nicht zuließen.
var leftover_count: int


static func create(new_container: ItemContainer, leftover: int) -> ContainerInsertion:
	assert(leftover >= 0, "Der Rest kann nicht negativ sein: %d" % leftover)
	var insertion := ContainerInsertion.new()
	insertion.container = new_container
	insertion.leftover_count = leftover
	return insertion
