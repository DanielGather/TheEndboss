class_name InputActionText
extends RefCounted
## Der Name der Taste einer InputMap-Action für Hinweistexte ("Beim Ziehen mit R drehen"). Der Text
## kommt aus der InputMap (Regel 3), nicht fest aus dem Code: Wer die Belegung ändert, ändert den
## Hinweis mit.

## Der Text, wenn eine Action keine Taste hat oder nicht existiert.
const NO_KEY_TEXT: String = "?"


## Der Name der ersten Taste dieser Action ("R", "Alt+Enter"); eine Action ohne Taste und eine
## unbekannte Action geben ein Fragezeichen.
static func get_key_text(action: StringName) -> String:
	if not InputMap.has_action(action):
		return NO_KEY_TEXT
	var action_events := InputMap.action_get_events(action)
	if action_events.is_empty():
		return NO_KEY_TEXT

	var first_event := action_events[0]
	if first_event is InputEventKey:
		# Die Taste an ihrer Stelle auf der Tastatur (`physical_keycode`, wie die Action sie belegt).
		return (first_event as InputEventKey).as_text_physical_keycode()
	return first_event.as_text()
