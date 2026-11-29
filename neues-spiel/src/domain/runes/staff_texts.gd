class_name StaffTexts
extends RefCounted
## Was ein Stab dem Spieler über sich sagt (Tooltip, Beute-Seite der Bosse): seine Runenplätze und
## seine Eigenschaft. Die Wortlaute stehen in der `StaffConfig`. Reine Funktionen (Regel 5).


## Die Zeile mit den Runenplätzen dieses Stabs bei dieser Qualität.
static func describe_slots(
	staff: StaffItemDef, quality: ItemQuality.Tier, config: StaffConfig
) -> String:
	return config.slots_format.format(
		{"count": str(StaffRules.support_slot_count_for(staff, quality, config))}
	)


## Die Zeile mit der Eigenschaft dieses Stabs; leer, wenn er keine hat.
static func describe_trait(staff: StaffItemDef, config: StaffConfig) -> String:
	if staff.staff_trait == null:
		return ""
	return config.trait_format.format(
		{"name": staff.staff_trait.display_name, "description": staff.staff_trait.describe()}
	)
