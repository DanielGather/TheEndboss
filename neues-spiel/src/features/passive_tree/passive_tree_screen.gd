class_name PassiveTreeScreen
extends FullscreenFeature
## Der Passivbaum im ganzen Fenster (Wunsch von Daniel vom 15.11.2026: „Der kann ruhig die ganze
## Bildschirmgröße einnehmen“). Die Navigation öffnet ihn wie den Dungeon
## (`FeatureEntry.fullscreen_scene`); der Knopf „Zurück“ der Seite und Esc bitten um das Schließen.


func _ready() -> void:
	(%PassiveTreePage as PassiveTreePage).back_requested.connect(exit_requested.emit)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	exit_requested.emit()
