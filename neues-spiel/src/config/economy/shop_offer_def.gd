class_name ShopOfferDef
extends Resource
## Eine Ware im Shop (PRD Gold 3.3): eine Tasche, ein Material oder ein Verbrauchsgut.

@export_group("Ware")
## Item-ID einer Tasche oder eines Materials; leer = Verbrauchsgut.
@export var item_id: String = ""
## ID eines Verbrauchsguts; leer = Item.
@export var consumable_id: String = ""
## So viele Stück bekommt man je Kauf.
@export var quantity: int = 1

@export_group("Kauf")
## Preis in Gold je Kauf.
@export var price: int = 1
## So viele Stück darf man insgesamt besitzen (0 = keine Grenze).
@export var owned_limit: int = 0


## Die ID der Ware (Item oder Verbrauchsgut).
func get_id() -> String:
	return item_id if consumable_id.is_empty() else consumable_id


func is_consumable() -> bool:
	return not consumable_id.is_empty()


## Prüft sich selbst (Regel 8). Ob es die Ware gibt, prüft `ShopConfig.find_content_problems`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.is_empty() == consumable_id.is_empty():
		problems.append("Genau eins von item_id und consumable_id muss gesetzt sein.")
	if quantity < 1:
		problems.append("quantity muss mindestens 1 sein (ist %d)." % quantity)
	if price < 1:
		problems.append("price muss mindestens 1 sein (ist %d)." % price)
	if owned_limit < 0:
		problems.append("owned_limit darf nicht negativ sein (ist %d)." % owned_limit)
	return problems
