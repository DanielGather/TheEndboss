class_name FrameDef
extends Resource
## Die Boni eines Rahmens (Juwelier). Ein Rahmen ist eine Ausrüstung (`GridEquipmentItemDef`) mit
## diesem Zusatz: Seine Form (`shape`, mit "O" für Bonusfelder, siehe `ItemShape`) belegt nur die
## Rahmenfelder, die Bonusfelder bleiben frei für andere Items. Jedes Ausrüstungs-Item, das komplett
## auf Bonusfeldern liegt, bekommt `item_bonus` auf alle seine Werte; ist jedes Bonusfeld belegt,
## kommt `complete_item_bonus` dazu. Beides zählt nur im aktiven Raster.

@export_group("Platzierungsbonus")
## Bonus auf alle Werte jedes Items, das komplett auf Bonusfeldern liegt. 0.10 = +10 %.
@export var item_bonus: float = 0.10

@export_group("Vollständigkeitsbonus")
## Zusätzlicher Bonus auf alle Werte der Items im Rahmen, wenn alle Bonusfelder belegt sind.
## 0.10 = weitere +10 %. Wird zu `item_bonus` addiert, nicht multipliziert.
@export var complete_item_bonus: float = 0.10


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Form des Items ein gültiger Rahmen ist,
## prüft `GridEquipmentItemDef`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_non_negative_problems("item_bonus", item_bonus))
	problems.append_array(
		ConfigChecks.find_non_negative_problems("complete_item_bonus", complete_item_bonus)
	)
	return problems
