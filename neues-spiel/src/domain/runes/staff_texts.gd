class_name StaffTexts
extends RefCounted
## Was ein Stab dem Spieler über sich sagt (Tooltip, Beute-Seite der Bosse): seinen
## Angriffsschaden, seine Runenplätze und seine Eigenschaft. Die Wortlaute stehen in der
## `StaffConfig`. Reine Funktionen (Regel 5).


## Die Zeile mit dem Angriffsschaden dieses Stabs (dem Grundwert des Charakters), in Prozent des
## Grundschadens wie im Charakter-Fenster („102 %“). Mit `quality_factor` über 1 steht der Schaden,
## der wirkt, und der Aufschlag der Qualität (`damage_quality_format`, Daniel 07.12.).
static func describe_damage(
	staff: StaffItemDef, config: StaffConfig, quality_factor: float = 1.0
) -> String:
	var damage := Stats.format_stat_value(
		Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE).format,
		staff.attack_damage * quality_factor
	)
	if quality_factor <= 1.0:
		return config.damage_format.format({"damage": damage})
	return (
		config
		. damage_quality_format
		. format(
			{
				"damage": damage,
				"quality": UpgradeStrengthTexts.format_number((quality_factor - 1.0) * 100.0),
			}
		)
	)


## Die Zeile mit den Runenplätzen dieses Stabs bei dieser Qualität. Würfelt der Stab seine Plätze
## und ist keine Instanz genannt, steht der Bereich da.
static func describe_slots(
	staff: StaffItemDef, quality: ItemQuality.Tier, config: StaffConfig, instance_id: String = ""
) -> String:
	var lowest := StaffRules.support_slot_count_for(staff, quality, config, instance_id)
	if instance_id.is_empty() and staff.support_slot_count_max > staff.support_slot_count:
		var highest := mini(
			staff.support_slot_count_max + config.get_extra_support_slots(quality),
			config.max_support_slots
		)
		if highest > lowest:
			return config.slots_range_format.format({"min": str(lowest), "max": str(highest)})
	return format_slots(lowest, config)


## Die Zeile mit genau `count` Plätzen für Unterstützungs-Runen („1 Unterstützungs-Rune“).
static func format_slots(count: int, config: StaffConfig) -> String:
	var slots_format := CountText.pick(count, config.slots_one_format, config.slots_format)
	return slots_format.format({"count": str(count)})


## Die Zeile mit der Eigenschaft dieses Stabs; leer, wenn er keine hat.
static func describe_trait(staff: StaffItemDef, config: StaffConfig) -> String:
	if staff.staff_trait == null:
		return ""
	return config.trait_format.format(
		{"name": staff.staff_trait.display_name, "description": staff.staff_trait.describe()}
	)
