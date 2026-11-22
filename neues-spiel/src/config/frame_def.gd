class_name FrameDef
extends Resource
## Ein Rahmen (Juwelier). Ein Rahmen ist eine Ausrüstung (`GridEquipmentItemDef`) mit diesem Zusatz:
## Seine Form (`shape`, mit "O" für Bonusfelder, siehe `ItemShape`) bestimmt die Fläche. Was ein
## Rahmen bewirkt, hängt seit PRD_Rahmen_Umrandung (22.11.2026) an seinem gewürfelten Typ
## (`FrameTypeConfig`), nicht an der Form; hier stehen nur noch die Angaben für den Katalog.

## Gruppe im Juwelier-Fenster (Katalog der Rahmen). Die Anzeigenamen der Gruppen stehen in der
## `JewelcraftingUiConfig`.
enum CatalogGroup {
	LARGE,
	SMALL,
	MULTI,
}

@export_group("Katalog")
## Gruppe im Juwelier-Fenster: Groß, Klein oder Mehrfach (mehrere getrennte Bonusflächen).
@export var catalog_group: CatalogGroup = CatalogGroup.LARGE
## Reihenfolge innerhalb der Gruppe im Juwelier-Fenster (kleiner = weiter oben).
@export var sort_order: int = 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Form des Items ein gültiger Rahmen ist,
## prüft `GridEquipmentItemDef`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	return problems
