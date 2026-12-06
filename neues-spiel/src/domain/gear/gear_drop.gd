class_name GearDrop
extends RefCounted
## Ein gefundenes Stück Ausrüstung, bevor es im Lager liegt (PRD Item-Affixe 4.6 und 4.7): welches
## Item, in welcher Qualität, mit welchem Kunstwerk-Effekt und was es gewürfelt hat. Ein Stab hat
## keine Affixe. Entsteht beim Fallen, liegt im Feld, zählt zur Beute des Laufs und wird am Ende
## gebucht (`GearGrant`); was keinen Platz findet, wartet als `GearDrop` im Spielstand. Nach
## `create` nie verändert.

## Die ID des Items (Rüstung, Schmuck oder Stab).
var item_id: String = ""
## Die Qualität des Stücks.
var quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Der Kunstwerk-Effekt, oder "" (nur bei Qualität Kunstwerk).
var artwork_effect_id: String = ""
## Was das Stück gewürfelt hat; `null` bei einem Stab.
var affixes: ItemAffixes = null
## Eines der sicheren Start-Teile einer neuen Figur (PRD 4.6)?
var is_starter: bool = false


static func create(
	dropped_item_id: String,
	dropped_quality: ItemQuality.Tier,
	effect_id: String,
	rolled: ItemAffixes,
	starter: bool = false
) -> GearDrop:
	assert(not dropped_item_id.is_empty(), "Ein Fund braucht ein Item.")
	var drop := GearDrop.new()
	drop.item_id = dropped_item_id
	drop.quality = dropped_quality
	drop.artwork_effect_id = effect_id
	drop.affixes = rolled
	drop.is_starter = starter
	return drop


func to_dict() -> Dictionary:
	return {
		"item": item_id,
		"quality": quality,
		"effect": artwork_effect_id,
		"affixes": {} if affixes == null else affixes.to_dict(),
		"starter": is_starter,
	}


## Aus dem Dokument; `null`, wenn Schlüssel oder Werte nicht passen.
static func from_dict(raw: Variant) -> GearDrop:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	var keys := ["item", "quality", "effect", "affixes", "starter"]
	if document.size() != keys.size() or not document.has_all(keys):
		return null
	var raw_quality: Variant = document["quality"]
	if typeof(document["item"]) != TYPE_STRING or (document["item"] as String).is_empty():
		return null
	if typeof(raw_quality) not in [TYPE_INT, TYPE_FLOAT]:
		return null
	if (
		not ItemQuality.Tier.values().has(int(raw_quality))
		or float(raw_quality) != int(raw_quality)
	):
		return null
	if typeof(document["effect"]) != TYPE_STRING or typeof(document["starter"]) != TYPE_BOOL:
		return null
	if typeof(document["affixes"]) != TYPE_DICTIONARY:
		return null
	var rolled: ItemAffixes = null
	if not (document["affixes"] as Dictionary).is_empty():
		rolled = ItemAffixes.from_dict(document["affixes"])
		if rolled == null:
			return null
	return create(
		document["item"] as String,
		int(raw_quality) as ItemQuality.Tier,
		document["effect"] as String,
		rolled,
		document["starter"] as bool
	)
