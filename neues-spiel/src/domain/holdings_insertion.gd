class_name HoldingsInsertion
extends RefCounted
## Das Ergebnis von `ItemHoldings.with_material_added`: der Bestand danach und wie viele Stück nicht
## mehr hineinpassten (0 = alles liegt drin).

## Der Bestand nach dem Einlegen.
var holdings: ItemHoldings
## Wie viele Stück übrig sind, weil in keiner passenden Tasche und im Lager kein Platz war.
var leftover_count: int


static func create(new_holdings: ItemHoldings, leftover: int) -> HoldingsInsertion:
	assert(leftover >= 0, "Der Rest kann nicht negativ sein: %d" % leftover)
	var insertion := HoldingsInsertion.new()
	insertion.holdings = new_holdings
	insertion.leftover_count = leftover
	return insertion
