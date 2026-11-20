class_name ItemCategory
extends RefCounted
## Die Kategorie eines Items für die Filter der Container (PRD Inventar 4.2): Material, Ausrüstung,
## Schmuck, Rahmen, Tasche, Station, Relikt. Die Kategorie ergibt sich aus der Art des Items, sie
## steht nicht in der Config.

enum Kind {
	MATERIAL,
	GEAR,
	JEWEL,
	FRAME,
	BAG,
	STATION,
	## Ein Relikt (PRD_Sockel_Praegen 4.5): nur im Lager erlaubt.
	RELIC,
}


## Die Kategorie dieses Items. Ein Item ohne eigene Art (Basisklasse) gibt es nie.
static func of(item: ItemDef) -> Kind:
	if item is RelicItemDef:
		return Kind.RELIC
	if item is BagItemDef:
		return Kind.BAG
	if item is StationItemDef:
		return Kind.STATION
	if item is GridEquipmentItemDef:
		match (item as GridEquipmentItemDef).equipment_slot:
			GridEquipmentItemDef.EquipmentSlot.FRAME:
				return Kind.FRAME
			GridEquipmentItemDef.EquipmentSlot.NECK, GridEquipmentItemDef.EquipmentSlot.RING:
				return Kind.JEWEL
		return Kind.GEAR
	return Kind.MATERIAL


## Dürfen Items dieser Kategorie nur direkt im Lager liegen (nicht im aktiven Raster, nicht in
## Taschen)? PRD Inventar 2, Entscheidung 3.
static func is_container_kind(kind: Kind) -> bool:
	return kind == Kind.BAG or kind == Kind.STATION
