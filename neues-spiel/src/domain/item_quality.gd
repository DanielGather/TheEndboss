class_name ItemQuality
extends RefCounted
## Die Qualitätsstufen eines hergestellten Items (PRD Crafting-Qualität 3). Die Stufe gehört zur
## Instanz, nicht zum Item-Typ (wie die Upgrade-Stufe). Werte, Farben und Chancen je Stufe stehen
## in der `QualityConfig`.

## Die Reihenfolge ist die der Stufen von schwach nach stark; sie wird gespeichert (Instanz-ID ->
## Zahl), neue Stufen kommen deshalb nur am Ende dazu.
enum Tier {
	NORMAL,
	GOOD,
	FINE,
	MASTERWORK,
	ARTWORK,
}


## Die Stufe dieser Instanz; eine Instanz ohne Eintrag ist Normal.
static func get_tier(item_qualities: Dictionary[String, int], instance_id: String) -> Tier:
	return item_qualities.get(instance_id, Tier.NORMAL) as Tier


## Name des Enum-Werts (z. B. "MASTERWORK") für Log- und Fehlermeldungen.
static func get_key_name(tier: Tier) -> String:
	return Tier.keys()[tier]
