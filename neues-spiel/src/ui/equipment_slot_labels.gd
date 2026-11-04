class_name EquipmentSlotLabels
extends RefCounted
## Deutsche Namen der Ausrüstungsart (EQUIPMENT_SLOT_LABELS in equipmentSlotLabels.ts in TheIdle),
## nur für die Anzeige (Schmiede-Fenster, Boss-Beute); sie haben keine Spielwirkung.


## Der Name der Ausrüstungsart ("Kopf", "Hände", ...). `UNSET` ist nur der Ausgangswert einer neuen
## Resource und hat keinen Namen.
static func get_label(equipment_slot: GridEquipmentItemDef.EquipmentSlot) -> String:
	var label := ""
	match equipment_slot:
		GridEquipmentItemDef.EquipmentSlot.UNSET:
			label = ""
		GridEquipmentItemDef.EquipmentSlot.HEAD:
			label = "Kopf"
		GridEquipmentItemDef.EquipmentSlot.CHEST:
			label = "Brust"
		GridEquipmentItemDef.EquipmentSlot.LEGS:
			label = "Beine"
		GridEquipmentItemDef.EquipmentSlot.WEAPON:
			label = "Waffe"
		GridEquipmentItemDef.EquipmentSlot.SHOULDERS:
			label = "Schultern"
		GridEquipmentItemDef.EquipmentSlot.HANDS:
			label = "Hände"
		GridEquipmentItemDef.EquipmentSlot.FEET:
			label = "Füße"
		GridEquipmentItemDef.EquipmentSlot.NECK:
			label = "Hals"
		GridEquipmentItemDef.EquipmentSlot.RING:
			label = "Ring"
		GridEquipmentItemDef.EquipmentSlot.FRAME:
			label = "Rahmen"
		_:
			assert(false, "Unbekannte Ausrüstungsart: %d" % equipment_slot)
	return label
