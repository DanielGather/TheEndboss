class_name ContainerTake
extends RefCounted
## Das Ergebnis von `ItemContainer.take`: der Container danach und wie viele Stück wirklich
## herausgenommen wurden (weniger als gewünscht, wenn nicht genug da war).

## Der Container nach dem Herausnehmen.
var container: ItemContainer
## Wie viele Stück herausgenommen wurden.
var taken_count: int


static func create(new_container: ItemContainer, taken: int) -> ContainerTake:
	assert(taken >= 0, "Es kann nicht eine negative Menge herausgenommen werden: %d" % taken)
	var result := ContainerTake.new()
	result.container = new_container
	result.taken_count = taken
	return result
