class_name ItemAffixes
extends RefCounted
## Was ein Rüstungs- oder Schmuckstück gewürfelt hat (PRD Item-Affixe 4.1): seinen Grundwert, seine
## Affixe, die Zahl seiner Sockel, woher es kommt und ob es verderbt ist. Liegt je Instanz in
## `GearAffixStore`. Die Affixe sind eine Liste: beim Fund zwei, nach dem Verderben (PRD
## Item-Umschmieden 6.3) null bis drei (Daniel am 06.12.2026: zwei offensive und zwei defensive
## vielleicht in einem späteren Update). Nach `create` nie verändert; die `with_*`-Kopien behalten,
## was sie nicht ändern.

## So viele Affixe trägt ein Stück höchstens (zwei vom Fund, einer vom Verderben).
const MAX_AFFIXES: int = 3

## Der Grundwert des Stücks, immer ein Charakterwert.
var base_value: RolledAffix = null
## Die Affixe des Stücks, null bis `MAX_AFFIXES`; keiner gleich dem Grundwert, keiner doppelt.
var affixes: Array[RolledAffix] = []
## So viele Sockel hat das Stück (beim Fund gewürfelt, PRD 4.7).
var socket_count: int = 0
## Woher das Stück kommt: die ID des Dungeons oder des Bosses. Bestimmt in Teil 2 die Tier-Grenze
## beim Umschmieden.
var origin_id: String = ""
## Ist das Stück verderbt (PRD Item-Umschmieden 6.1)? Dann lässt es sich nicht mehr umschmieden und
## nicht erneut verderben; Sockel, Prägen, Einschmelzen, Verkaufen und Ausrüsten gehen weiter.
var is_corrupted: bool = false


static func create(
	rolled_base: RolledAffix,
	rolled_affixes: Array[RolledAffix],
	sockets: int,
	origin: String,
	corrupted: bool = false
) -> ItemAffixes:
	assert(rolled_base != null, "Ein Stück braucht einen Grundwert.")
	assert(sockets >= 0, "Sockel sind nie negativ: %d" % sockets)
	assert(rolled_affixes.size() <= MAX_AFFIXES, "Höchstens %d Affixe." % MAX_AFFIXES)
	var item_affixes := ItemAffixes.new()
	item_affixes.base_value = rolled_base
	item_affixes.affixes = rolled_affixes.duplicate()
	item_affixes.socket_count = sockets
	item_affixes.origin_id = origin
	item_affixes.is_corrupted = corrupted
	return item_affixes


## Eine Kopie mit diesem Grundwert und diesen Affixen; Sockel, Herkunft und Verderbnis bleiben.
func with_values(rolled_base: RolledAffix, rolled_affixes: Array[RolledAffix]) -> ItemAffixes:
	return create(rolled_base, rolled_affixes, socket_count, origin_id, is_corrupted)


## Eine Kopie mit so vielen Sockeln; alles andere bleibt.
func with_socket_count(sockets: int) -> ItemAffixes:
	return create(base_value, affixes, sockets, origin_id, is_corrupted)


## Eine verderbte Kopie; alles andere bleibt.
func with_corruption() -> ItemAffixes:
	return create(base_value, affixes, socket_count, origin_id, true)


## Grundwert und Affixe in einer Liste, der Grundwert zuerst.
func get_all() -> Array[RolledAffix]:
	var all: Array[RolledAffix] = [base_value]
	all.append_array(affixes)
	return all


## Das Durchschnitts-Tier aller Plätze, gerundet; ein halbes Tier zählt zum schlechteren (T6 und
## T5 → T6). Stückzahl-Affixe zählen nicht. 0, wenn kein Platz einen Tier hat.
func get_average_tier() -> int:
	var tier_sum := 0
	var tier_count := 0
	for rolled in get_all():
		if rolled.tier != RolledAffix.NO_TIER:
			tier_sum += rolled.tier
			tier_count += 1
	if tier_count == 0:
		return 0
	return roundi(float(tier_sum) / tier_count)


func to_dict() -> Dictionary:
	var written_affixes: Array = []
	for rolled in affixes:
		written_affixes.append(rolled.to_dict())
	return {
		"base": base_value.to_dict(),
		"affixes": written_affixes,
		"sockets": socket_count,
		"origin": origin_id,
		"corrupted": is_corrupted,
	}


## Aus dem Dokument; `null`, wenn Schlüssel oder Werte nicht passen.
static func from_dict(raw: Variant) -> ItemAffixes:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	var keys := ["base", "affixes", "sockets", "origin", "corrupted"]
	if document.size() != keys.size() or not document.has_all(keys):
		return null
	if typeof(document["corrupted"]) != TYPE_BOOL:
		return null
	var rolled_base := RolledAffix.from_dict(document["base"])
	var raw_sockets: Variant = document["sockets"]
	if rolled_base == null or typeof(document["affixes"]) != TYPE_ARRAY:
		return null
	if typeof(raw_sockets) not in [TYPE_INT, TYPE_FLOAT] or float(raw_sockets) < 0.0:
		return null
	if (
		float(raw_sockets) != floorf(float(raw_sockets))
		or typeof(document["origin"]) != TYPE_STRING
	):
		return null
	if (document["affixes"] as Array).size() > MAX_AFFIXES:
		return null
	var rolled_affixes: Array[RolledAffix] = []
	var seen_ids: Array[StringName] = [rolled_base.affix_id]
	for raw_affix: Variant in document["affixes"] as Array:
		var rolled := RolledAffix.from_dict(raw_affix)
		if rolled == null or seen_ids.has(rolled.affix_id):
			return null
		seen_ids.append(rolled.affix_id)
		rolled_affixes.append(rolled)
	return create(
		rolled_base,
		rolled_affixes,
		int(raw_sockets),
		document["origin"] as String,
		document["corrupted"] as bool
	)
