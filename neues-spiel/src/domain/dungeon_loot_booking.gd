class_name DungeonLootBooking
extends RefCounted
## Das Ergebnis von `DungeonLoot.apply_dungeon_loot`: der Bestand nach dem Ablegen und die Menge je
## Item, die keinen Platz mehr fand.

## Der Bestand mit der abgelegten Beute.
var holdings: ItemHoldings
## Item-ID -> Menge, die verfallen ist, weil Taschen und Lager voll waren. Leer, wenn alles passte.
var lost_quantities: Dictionary[String, int] = {}


static func create(new_holdings: ItemHoldings, lost: Dictionary[String, int]) -> DungeonLootBooking:
	assert(new_holdings != null, "Eine Buchung braucht den neuen Bestand.")
	var booking := DungeonLootBooking.new()
	booking.holdings = new_holdings
	booking.lost_quantities = lost
	return booking
