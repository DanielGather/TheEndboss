class_name MintedRelic
extends RefCounted
## Ein Relikt mit seinen Würfen (PRD_Sockel_Praegen 5.2): geprägt an einem Item (ein 1×2-Relikt ist
## ein Eintrag und belegt zwei Sockel) oder gefunden und wartend auf Platz im Lager. Nach `create`
## nie verändert.

var relic_id: String
## Normierte Würfe (0 bis 1), Reihenfolge wie `RelicDef.rolls`.
var rolls_t: PackedFloat32Array


static func create(new_relic_id: String, new_rolls_t: PackedFloat32Array) -> MintedRelic:
	var minted := MintedRelic.new()
	minted.relic_id = new_relic_id
	minted.rolls_t = new_rolls_t.duplicate()
	return minted


## Aus dem Spielstand; `null`, wenn der Eintrag nicht passt.
static func from_dict(raw: Variant) -> MintedRelic:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if document.size() != 2 or typeof(document.get("relic_id")) != TYPE_STRING:
		return null
	var rolls_t: Variant = read_rolls(document.get("rolls_t"))
	if rolls_t == null:
		return null
	return create(document["relic_id"], rolls_t)


## Würfe aus dem Spielstand: eine Liste von Zahlen von 0 bis 1; `null` sonst.
static func read_rolls(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_ARRAY:
		return null
	var rolls_t := PackedFloat32Array()
	for raw_t: Variant in raw:
		if typeof(raw_t) not in [TYPE_INT, TYPE_FLOAT] or float(raw_t) < 0.0 or float(raw_t) > 1.0:
			return null
		rolls_t.append(float(raw_t))
	return rolls_t


## Für den Spielstand.
func to_dict() -> Dictionary:
	return {"relic_id": relic_id, "rolls_t": Array(rolls_t)}
