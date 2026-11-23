class_name SocketConfig
extends Resource
## Wie viele Sockel ein Item trägt (PRD_Sockel_Praegen 5.1). Die Zahl wird nie gespeichert, sondern
## immer aus Item-Art und Qualität berechnet (`SocketRules.count_for`); so haben alle vorhandenen
## Items sofort Sockel. Ein Item kann sie mit `socket_override` fest vorgeben.

## Sockel je Qualitätsstufe (Reihenfolge Normal, Gut, Erlesen, Meisterwerk, Kunstwerk); gilt für
## Items mit Qualität (aktuell Schmuck).
@export var sockets_by_quality: Array[int] = [1, 1, 1, 2, 2]
## Sockel für Ausrüstung ohne Qualität (Schmiedeteile, Boss-Beute).
@export var sockets_without_quality: int = 1
## Sockel für Rahmen.
@export var sockets_frames: int = 0
## Höchstens so viele Sockel trägt ein Item mit Extra-Sockeln aus Essenzen (PRD Essenzen 2).
@export var max_sockets: int = 4
## Ausrüstungsarten, die überhaupt Sockel tragen (Daniel, 22.11.2026: Kopf, Schultern, Halskette und
## Ring, erst mal). Alle anderen haben keinen; ein `socket_override` am Item gewinnt trotzdem.
@export var socket_slots: Array[GridEquipmentItemDef.EquipmentSlot] = [
	GridEquipmentItemDef.EquipmentSlot.HEAD,
	GridEquipmentItemDef.EquipmentSlot.SHOULDERS,
	GridEquipmentItemDef.EquipmentSlot.NECK,
	GridEquipmentItemDef.EquipmentSlot.RING,
]


## Die Sockel einer Qualitätsstufe.
func get_for_quality(tier: ItemQuality.Tier) -> int:
	return sockets_by_quality[tier] if tier < sockets_by_quality.size() else 0


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if sockets_by_quality.size() != ItemQuality.Tier.size():
		problems.append(
			(
				"sockets_by_quality braucht %d Werte (hat %d)."
				% [ItemQuality.Tier.size(), sockets_by_quality.size()]
			)
		)
	for index in sockets_by_quality.size():
		if sockets_by_quality[index] < 0:
			problems.append("sockets_by_quality[%d] darf nicht negativ sein." % index)
	if socket_slots.has(GridEquipmentItemDef.EquipmentSlot.UNSET):
		problems.append("socket_slots darf UNSET nicht enthalten.")
	for count_name: String in ["sockets_without_quality", "sockets_frames", "max_sockets"]:
		if int(get(count_name)) < 0:
			problems.append("%s darf nicht negativ sein." % count_name)
	return problems
