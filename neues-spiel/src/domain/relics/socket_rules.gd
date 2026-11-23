class_name SocketRules
extends RefCounted
## Wie viele Sockel ein Item trägt (PRD_Sockel_Praegen 5.1). Nie gespeichert, immer berechnet: Eine
## feste Zahl am Item (`socket_override`) gewinnt; eine Ausrüstungsart außerhalb von
## `SocketConfig.socket_slots` hat keine (PRD Essenzen, Daniel 22.11.2026); Rahmen haben
## `sockets_frames`; Items mit Qualität (Schmuck oder eine Stufe über Normal, z. B. Boss-Beute
## „Gut“) folgen der Stufe; alle übrigen Ausrüstungen haben `sockets_without_quality`.
## Nicht-Ausrüstung hat keine Sockel. Extra-Sockel aus Essenzen kommen dazu, wenn das Item überhaupt
## Sockel hat, bis höchstens `SocketConfig.max_sockets` (PRD Essenzen 2).


static func count_for(
	item: ItemDef, quality: ItemQuality.Tier, config: SocketConfig, extra_sockets: int = 0
) -> int:
	var base_count := _count_without_extra(item, quality, config)
	if base_count == 0 or extra_sockets <= 0:
		return base_count
	return maxi(base_count, mini(base_count + extra_sockets, config.max_sockets))


static func _count_without_extra(
	item: ItemDef, quality: ItemQuality.Tier, config: SocketConfig
) -> int:
	var equipment := item as GridEquipmentItemDef
	if equipment == null:
		return 0
	if equipment.socket_override >= 0:
		return equipment.socket_override
	if not config.socket_slots.has(equipment.equipment_slot):
		return 0
	var kind := ItemCategory.of(item)
	if kind == ItemCategory.Kind.FRAME:
		return config.sockets_frames
	if kind == ItemCategory.Kind.JEWEL or quality != ItemQuality.Tier.NORMAL:
		return config.get_for_quality(quality)
	return config.sockets_without_quality
