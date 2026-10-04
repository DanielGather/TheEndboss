extends GutTest

# Portiert aus equipmentSlotLabels.ts (TheIdle), ohne TS-Test (die Referenz hat keinen dafür):
# deutsche Namen der Ausrüstungsart (`equipment_slot` am Item), nur für die Anzeige
# (Schmiede-Fenster,
# Boss-Beute), ohne Spielwirkung. Die erwarteten Texte sind die der Referenz
# (`EQUIPMENT_SLOT_LABELS`).


func test_every_slot_has_the_label_of_the_reference_project() -> void:
	var expected_labels: Dictionary[GridEquipmentItemDef.EquipmentSlot, String] = {
		GridEquipmentItemDef.EquipmentSlot.HEAD: "Kopf",
		GridEquipmentItemDef.EquipmentSlot.CHEST: "Brust",
		GridEquipmentItemDef.EquipmentSlot.LEGS: "Beine",
		GridEquipmentItemDef.EquipmentSlot.WEAPON: "Waffe",
		GridEquipmentItemDef.EquipmentSlot.SHOULDERS: "Schultern",
		GridEquipmentItemDef.EquipmentSlot.HANDS: "Hände",
		GridEquipmentItemDef.EquipmentSlot.FEET: "Füße",
		GridEquipmentItemDef.EquipmentSlot.NECK: "Hals",
		GridEquipmentItemDef.EquipmentSlot.RING: "Ring",
	}

	for slot in expected_labels:
		assert_eq(EquipmentSlotLabels.get_label(slot), expected_labels[slot], str(slot))


func test_every_real_equipment_item_has_a_label() -> void:
	var game_content := load("res://src/config/game_content.tres") as GameContent

	for item in game_content.items:
		if item is GridEquipmentItemDef:
			var label := EquipmentSlotLabels.get_label(
				(item as GridEquipmentItemDef).equipment_slot
			)
			assert_false(label.is_empty(), item.id)
