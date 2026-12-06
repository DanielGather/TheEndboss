class_name SocketRules
extends RefCounted
## Wie viele Sockel ein Item trägt (PRD_Sockel_Praegen 5.1). Nie gespeichert, immer berechnet: Eine
## feste Zahl am Item (`socket_override`) gewinnt; eine Ausrüstungsart außerhalb von
## `SocketConfig.socket_slots` hat keine (PRD Essenzen, Daniel 22.11.2026); Rahmen haben
## `sockets_frames`; Items mit Qualität (Schmuck oder eine Stufe über Normal, z. B. Boss-Beute
## „Gut“) folgen der Stufe; alle übrigen Ausrüstungen haben `sockets_without_quality`.
## Nicht-Ausrüstung hat keine Sockel.


static func count_for(item: ItemDef, quality: ItemQuality.Tier, config: SocketConfig) -> int:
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
