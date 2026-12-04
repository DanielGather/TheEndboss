class_name VocationScreen
extends FullscreenFeature
## Das Berufungs-Fenster im ganzen Fenster (PRD Berufungen und Passivbaum 4.5: „Vollbild wie der
## Passivbaum“). Die Navigation öffnet es (`FeatureEntry.fullscreen_scene`); „Zurück“ und Esc bitten
## um das Schließen. Esc beendet erst den laufenden Wahl-Moment und den Wechsel
## (`VocationPage.handle_cancel`). Hält den Hintergrund (Shader) und die Schicht des Wahl-Moments
## und gibt beide der Seite.

@onready var _page: VocationPage = %VocationPage


func _ready() -> void:
	_page.back_requested.connect(exit_requested.emit)
	var backdrop := %VocationBackdrop as ColorRect
	_page.attach_stage(
		backdrop.material as ShaderMaterial, %VocationChoiceShow as VocationChoiceShow
	)


func get_page() -> VocationPage:
	return _page


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if not _page.handle_cancel():
		exit_requested.emit()
