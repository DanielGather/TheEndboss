class_name CorruptedRunes
extends RefCounted
## Alle verderbten Runen des Spielers (PRD Barriere/Schwarzglut/Verderben 6.6, Schlüssel
## `corrupted_runes` in der Meta-Progression, seit Schema 28; Muster `RelicHoldings`): je Stück
## seine Daten unter seiner Instanz-ID, egal ob es im Lager liegt (Eintrag im Raster mit dieser
## Instanz-ID) oder in einem Runenplatz steckt (`SocketedRune.instance_id`), und der Zähler der
## Instanz-IDs. Die Daten verschwinden erst mit dem Stück (Zerlegen, Zerstören). Nach `create` nie
## verändert; jede Änderung gibt ein neues Objekt zurück.

## Präfix der Instanz-IDs der verderbten Runen.
const INSTANCE_ID_PREFIX: String = "corrupted-rune-"

## Instanz-ID -> Stück.
var runes: Dictionary[String, CorruptedRune] = {}
## Die Nummer der nächsten Instanz-ID; sie sinkt nie, eine ID wird nie zweimal vergeben.
var next_rune_number: int = 0


static func create_empty() -> CorruptedRunes:
	return CorruptedRunes.new()


## Das Stück mit dieser Instanz-ID, oder `null`.
func get_rune(instance_id: String) -> CorruptedRune:
	return runes.get(instance_id)


## Die Instanz-ID, die das nächste Stück bekommt.
func next_instance_id() -> String:
	return INSTANCE_ID_PREFIX + str(next_rune_number)


## Mit einem neuen Stück unter `next_instance_id()`; der Zähler rückt weiter.
func with_new_rune(
	rune_id: StringName,
	level: int,
	bonus_id: StringName = &"",
	bonus_element: Element.Kind = Element.Kind.NONE
) -> CorruptedRunes:
	var rune := CorruptedRune.create(next_instance_id(), rune_id, level, bonus_id, bonus_element)
	assert(rune != null, "Ungültige verderbte Rune: %s Stufe %d" % [rune_id, level])
	var store := _copy()
	store.runes[rune.instance_id] = rune
	store.next_rune_number += 1
	return store


## Ohne das Stück mit dieser Instanz-ID (zerlegt, zerstört, verloren).
func without_rune(instance_id: String) -> CorruptedRunes:
	var store := _copy()
	store.runes.erase(instance_id)
	return store


## Für den Spielstand.
func to_dict() -> Dictionary:
	var written := {}
	for instance_id in runes:
		written[instance_id] = runes[instance_id].to_dict()
	return {"runes": written, "next_rune_number": next_rune_number}


## Das Gegenstück zu `to_dict`; `null`, wenn die Form nicht passt. Ob die Stücke zum Besitz passen,
## prüft `SaveContentCheck`.
static func from_dict(raw: Variant) -> CorruptedRunes:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document: Dictionary = raw
	var number: Variant = document.get("next_rune_number")
	if (
		document.size() != 2
		or typeof(document.get("runes")) != TYPE_DICTIONARY
		or typeof(number) not in [TYPE_INT, TYPE_FLOAT]
		or int(number) < 0
	):
		return null
	var store := CorruptedRunes.new()
	store.next_rune_number = int(number)
	for instance_id: Variant in document["runes"]:
		if typeof(instance_id) != TYPE_STRING:
			return null
		var rune := CorruptedRune.from_dict(instance_id, document["runes"][instance_id])
		if rune == null:
			return null
		store.runes[instance_id] = rune
	return store


func _copy() -> CorruptedRunes:
	var store := CorruptedRunes.new()
	store.runes = runes.duplicate()
	store.next_rune_number = next_rune_number
	return store
