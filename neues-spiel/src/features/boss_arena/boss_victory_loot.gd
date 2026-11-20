class_name BossVictoryLoot
extends RefCounted
## Was ein Boss-Sieg an Beute bringt (PRD_Beute_Fortschrittskette 4.5): die Item-Auswahl (noch nicht
## abgeholt), das Material (schon gutgeschrieben) und der Einmal-Hinweis beim ersten Eisenerz.
## Kommt aus `BossRunBooking.book_victory_loot`. Nach `create` nie verändert.

## Die Item-Auswahl (`null`, wenn der Boss keine Items hat).
var offer: BossLootOffer
## Das gutgeschriebene Material (Item-ID -> Menge), leer ohne Material.
var material: Dictionary[String, int] = {}
## Der Einmal-Hinweis beim ersten Eisenerz, leer sonst.
var loot_hint: String = ""


static func create(
	loot_offer: BossLootOffer, booked_material: Dictionary[String, int], hint: String
) -> BossVictoryLoot:
	var victory_loot := BossVictoryLoot.new()
	victory_loot.offer = loot_offer
	victory_loot.material = booked_material.duplicate()
	victory_loot.loot_hint = hint
	return victory_loot
