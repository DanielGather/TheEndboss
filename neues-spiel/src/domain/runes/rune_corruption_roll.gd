class_name RuneCorruptionRoll
extends RefCounted
## Was der Wurf beim Verderben ergeben hat (`RuneCorruption.roll`): der Ausgang und die Daten der
## verderbten Rune danach. Beim Ausgang „Zerbricht“ gibt es keine Rune mehr; Rune und Stufe nennen
## dann die zerbrochene. Nach `create` nie verändert.

## Der Ausgang.
var result: RuneCorruption.Result
## Die Rune danach (bei Umformung die neue).
var rune_id: StringName
## Ihre Stufe danach (bei Überladen eine höher).
var level: int
## Der Zusatzbonus; leer außer beim Ausgang „Zusatzbonus“.
var bonus_id: StringName = &""
## Das mitgewürfelte Element des Bonus; NONE = keins.
var bonus_element: Element.Kind = Element.Kind.NONE


static func create(
	rolled_result: RuneCorruption.Result,
	rolled_rune_id: StringName,
	rolled_level: int,
	rolled_bonus_id: StringName = &"",
	rolled_element: Element.Kind = Element.Kind.NONE
) -> RuneCorruptionRoll:
	var roll := RuneCorruptionRoll.new()
	roll.result = rolled_result
	roll.rune_id = rolled_rune_id
	roll.level = rolled_level
	roll.bonus_id = rolled_bonus_id
	roll.bonus_element = rolled_element
	return roll
