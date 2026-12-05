class_name CorruptedRune
extends RefCounted
## Eine verderbte Rune (PRD Barriere/Schwarzglut/Verderben 6.6): ein Einzelstück mit eigener
## Instanz-ID, das im Lager oder in einem Runenplatz liegt. Hier steht, was das Verderben daraus
## gemacht hat: Rune und Stufe, der Zusatzbonus (leer bei Überladen, Umformung und „Nichts“) und die
## gewürfelten Daten des Bonus (das zweite Element bei „Elementgeprägt“). Nach `create` nie
## verändert.

## Die Instanz-ID des Stücks (`CorruptedRunes.INSTANCE_ID_PREFIX` + Nummer).
var instance_id: String
## Kennung der Unterstützungs-Rune (`SupportRuneDef.id`).
var rune_id: StringName
## Ihre Stufe (ab 1; durch Überladen bis `RuneConfig.max_item_level`).
var level: int
## Der Zusatzbonus; leer = keiner.
var bonus_id: StringName = &""
## Das beim Verderben gewürfelte Element des Bonus; NONE = keins.
var bonus_element: Element.Kind = Element.Kind.NONE


## Das Stück; `null` bei leerer Instanz-ID oder Rune oder einer Stufe unter 1.
static func create(
	piece_id: String,
	corrupted_rune_id: StringName,
	rune_level: int,
	rolled_bonus_id: StringName = &"",
	rolled_element: Element.Kind = Element.Kind.NONE
) -> CorruptedRune:
	if piece_id.is_empty() or String(corrupted_rune_id).is_empty() or rune_level < 1:
		return null
	var rune := CorruptedRune.new()
	rune.instance_id = piece_id
	rune.rune_id = corrupted_rune_id
	rune.level = rune_level
	rune.bonus_id = rolled_bonus_id
	rune.bonus_element = rolled_element
	return rune


## Hat das Verderben einen Zusatzbonus gebracht?
func has_bonus() -> bool:
	return not String(bonus_id).is_empty()


## Für den Spielstand (die Instanz-ID ist dort der Schlüssel, `CorruptedRunes.to_dict`).
func to_dict() -> Dictionary:
	return {
		"rune": String(rune_id),
		"level": level,
		"bonus": String(bonus_id),
		"bonus_element": String(Element.Kind.keys()[bonus_element]).to_lower(),
	}


## Das Gegenstück zu `to_dict`; `null`, wenn die Form nicht passt (Zahlen aus JSON sind `float`).
static func from_dict(piece_id: String, raw: Variant) -> CorruptedRune:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document: Dictionary = raw
	var raw_level: Variant = document.get("level")
	var is_whole_level: bool = (
		typeof(raw_level) == TYPE_INT
		or (
			typeof(raw_level) == TYPE_FLOAT
			and is_finite(raw_level)
			and raw_level == floorf(raw_level)
		)
	)
	if (
		document.size() != 4
		or typeof(document.get("rune")) != TYPE_STRING
		or not is_whole_level
		or typeof(document.get("bonus")) != TYPE_STRING
		or typeof(document.get("bonus_element")) != TYPE_STRING
	):
		return null
	var element_index := Element.Kind.keys().find((document["bonus_element"] as String).to_upper())
	if element_index < 0:
		return null
	return create(
		piece_id,
		StringName(document["rune"]),
		int(raw_level),
		StringName(document["bonus"]),
		element_index as Element.Kind
	)
