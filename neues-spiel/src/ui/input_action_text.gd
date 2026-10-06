class_name InputActionText
extends RefCounted
## Der Name der Taste einer InputMap-Action für Hinweistexte ("Beim Ziehen mit R drehen"). Der Text
## kommt aus der InputMap (Regel 3), nicht fest aus dem Code: Wer die Belegung ändert, ändert den
## Hinweis mit. Die Namen der Engine sind englisch; wo es einen deutschen Namen gibt (Leertaste,
## Linksklick, Esc) oder ein Zeichen (die Pfeiltasten), steht er in `GERMAN_NAMES`.

## Der Text, wenn eine Action keine Taste hat oder nicht existiert.
const NO_KEY_TEXT: String = "?"

## Deutsche Namen für die Namen der Engine; ein Name, der hier fehlt, bleibt, wie die Engine ihn
## nennt ("Alt+Enter" wird je Teil vor und nach dem "+" übersetzt: "Ctrl+Leertaste").
const GERMAN_NAMES: Dictionary[String, String] = {
	"Space": "Leertaste",
	"Escape": "Esc",
	"Left Mouse Button": "Linksklick",
	"Right Mouse Button": "Rechtsklick",
	"Middle Mouse Button": "Mittelklick",
	"Left": "←",
	"Right": "→",
	"Up": "↑",
	"Down": "↓",
}


## Der Name der ersten Taste dieser Action ("R", "Alt+Enter", "Leertaste", "Linksklick"); eine
## Action ohne Taste und eine unbekannte Action geben ein Fragezeichen.
static func get_key_text(action: StringName) -> String:
	if not InputMap.has_action(action):
		return NO_KEY_TEXT
	var action_events := InputMap.action_get_events(action)
	if action_events.is_empty():
		return NO_KEY_TEXT

	var first_event := action_events[0]
	var engine_text := first_event.as_text()
	if first_event is InputEventKey:
		engine_text = _get_key_name(first_event as InputEventKey)
	return _translate(engine_text)


## Die Namen der ersten Tasten mehrerer Actions in einem Text: Haben alle einen Namen aus einem
## Zeichen, stehen sie dicht beieinander ("WASD"), sonst getrennt durch "/" ("Up/Left").
static func get_keys_text(actions: Array[StringName]) -> String:
	var key_texts: Array[String] = []
	var are_all_single_characters := true
	for action in actions:
		var key_text := get_key_text(action)
		key_texts.append(key_text)
		if key_text.length() != 1:
			are_all_single_characters = false
	return ("" if are_all_single_characters else "/").join(key_texts)


## Die Taste an ihrer Stelle auf der Tastatur (`physical_keycode`, wie die meisten Actions sie
## belegen); eine Action, die an den Tastencode gebunden ist (`ui_cancel`), nennt diesen.
static func _get_key_name(key_event: InputEventKey) -> String:
	if key_event.physical_keycode != KEY_NONE:
		return key_event.as_text_physical_keycode()
	return key_event.as_text_keycode()


static func _translate(engine_text: String) -> String:
	var translated_parts: Array[String] = []
	for part in engine_text.split("+"):
		translated_parts.append(GERMAN_NAMES.get(part, part))
	return "+".join(translated_parts)
