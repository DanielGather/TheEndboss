class_name BossVictoryLoot
extends RefCounted
## Was ein Boss-Sieg an Beute bringt (PRD_Beute_Fortschrittskette 4.5): die Item-Auswahl (noch nicht
## abgeholt), das Material (schon gutgeschrieben), der Einmal-Hinweis beim ersten Eisenerz und die
## gefundenen Unikate (schon im Lager oder wartend, PRD Boss-Ressourcen und Unikate 5.5).
## Kommt aus `BossRunBooking.book_victory_loot`. Nach `create` nie verändert.

## Die Item-Auswahl (`null`, wenn der Boss keine Items hat).
var offer: BossLootOffer
## Das gutgeschriebene Material (Item-ID -> Menge), leer ohne Material.
var material: Dictionary[String, int] = {}
## Der Einmal-Hinweis beim ersten Eisenerz, leer sonst.
var loot_hint: String = ""
## Die gefundenen Unikate dieses Sieges, meist keines.
var unique_drops: Array[GearDrop] = []


static func create(
	loot_offer: BossLootOffer,
	booked_material: Dictionary[String, int],
	hint: String,
	found_uniques: Array[GearDrop] = []
) -> BossVictoryLoot:
	var victory_loot := BossVictoryLoot.new()
	victory_loot.offer = loot_offer
	victory_loot.material = booked_material.duplicate()
	victory_loot.loot_hint = hint
	victory_loot.unique_drops = found_uniques.duplicate()
	return victory_loot
