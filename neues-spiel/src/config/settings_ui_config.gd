class_name SettingsUiConfig
extends Resource
## Texte und Maße des Einstellungen-Fensters (`SettingsWindow`, PRD Sound-System 3; neu, ohne
## Vorbild in der Referenz). Die Vorlagen haben benannte Platzhalter in geschweiften Klammern
## (`{percent}`); `validate()` prüft, dass jeder da ist.

@export_group("Texte")
## Überschrift des Fensters.
@export var title: String = "Einstellungen"
## Überschrift des Abschnitts mit den Lautstärken.
@export var audio_section_title: String = "Ton"
## Beschriftung des Reglers für den Kanal "Gesamt".
@export var master_label: String = "Gesamt"
## Beschriftung des Reglers für den Kanal "Ambiente" (Loops je Bildschirm, später Musik).
@export var ambience_label: String = "Ambiente"
## Beschriftung des Reglers für den Kanal "Effekte" (Kampf, Zauber, Treffer, Herstellen).
@export var sfx_label: String = "Effekte"
## Beschriftung des Reglers für den Kanal "Oberfläche" (Knöpfe, Fenster, Inventar).
@export var ui_label: String = "Oberfläche"
## Anzeige neben einem Regler; Platzhalter `{percent}` (0 bis 100).
@export var percent_format: String = "{percent} %"
## Überschrift des Abschnitts mit der UI-Größe (PRD UI-Überarbeitung 3).
@export var display_section_title: String = "Darstellung"
## Beschriftung des Reglers für die UI-Größe (Maßstab der ganzen Oberfläche, nicht der Spielwelt).
@export var ui_scale_label: String = "UI-Größe"
## Beschriftung des Schalters, mit dem Animationen der Oberfläche sofort im Endzustand stehen.
@export var reduce_motion_label: String = "Animationen reduzieren"
## Beschriftung des Schalters, der Lichtblitze und Lichter im Kampf stark dämpft (Barrierefreiheit,
## PRD Elemente und Zustände 6.5).
@export var reduce_flashing_label: String = "Blitzen verringern"
## Beschriftung des Schalters, der allen Ton stumm macht.
@export var muted_label: String = "Ton aus"
## Knopf, der alle Lautstärken auf die Standardwerte zurücksetzt.
@export var defaults_button: String = "Standard"
## Kurze Rückfrage nach „Standard“ (PRD GUI-Untermenüs P17): nennt, was zurückgesetzt wird und was
## bleibt. Erst „Zurücksetzen“ setzt die Werte.
@export var defaults_question: String = (
	"Lautstärken, UI-Größe und „Animationen reduzieren“ auf Standard setzen? " + "„Ton aus“ bleibt."
)
## Knopf der Rückfrage, der die Standardwerte wirklich setzt.
@export var defaults_confirm_button: String = "Zurücksetzen"
## Knopf der Rückfrage, der nichts ändert (hat beim Öffnen der Frage den Fokus).
@export var defaults_cancel_button: String = "Abbrechen"
## Überschrift des Abschnitts zur Steuerung (PRD GUI-Untermenüs 4.13; es gibt keine eigene
## Tastenbelegung, der Abschnitt verweist auf die Enzyklopädie).
@export var controls_section_title: String = "Steuerung"
## Verweis im Abschnitt „Steuerung“: wo die Tasten stehen.
@export var controls_hint: String = "Alle Tasten stehen in der Enzyklopädie unter „Erste Schritte“."
## Knopf, der das Fenster schließt.
@export var close_button: String = "Schließen"
## Meldung, wenn die Einstellungen nicht gespeichert werden konnten.
@export var save_failed_text: String = "Speichern fehlgeschlagen. Die Werte gelten bis zum Beenden."
## Knopf in der Seitenleiste des Hauptfensters, der das Fenster öffnet (das Symbol steht in der
## `NavigationUiConfig`).
@export var open_button: String = "Einstellungen"
## Knopf im Pausenmenü von Dungeon und Boss-Kampf, der das Fenster öffnet.
@export var pause_menu_button: String = "Einstellungen"

@export_group("Regler")
## Schrittweite der Regler in Prozent (1 bis 100).
@export var step_percent: int = 5
## Mindestbreite eines Reglers in Pixeln der Basisauflösung (1920 x 1080).
@export var slider_width_px: int = 320
## Mindesthöhe eines Reglers in Pixeln der Basisauflösung (gut zu treffen mit der Maus).
@export var slider_height_px: int = 32
## Mindestbreite der Prozentanzeige neben einem Regler in Pixeln der Basisauflösung.
@export var percent_label_width_px: int = 80
## Mindestbreite der Beschriftung eines Reglers in Pixeln der Basisauflösung.
@export var name_label_width_px: int = 160

@export_group("Probeton")
## Beim Bewegen des Reglers "Effekte" erklingt dieses Ereignis, damit man hört, was man einstellt.
@export var sfx_preview_event: SoundEvent.Id = SoundEvent.Id.LEVEL_UP
## Beim Bewegen des Reglers "Oberfläche" erklingt dieses Ereignis.
@export var ui_preview_event: SoundEvent.Id = SoundEvent.Id.UI_POP
## Der Probeton erklingt höchstens so oft: Mindestabstand in Millisekunden.
@export var preview_min_interval_ms: int = 250


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"title": PackedStringArray(),
		"audio_section_title": PackedStringArray(),
		"master_label": PackedStringArray(),
		"ambience_label": PackedStringArray(),
		"sfx_label": PackedStringArray(),
		"ui_label": PackedStringArray(),
		"display_section_title": PackedStringArray(),
		"ui_scale_label": PackedStringArray(),
		"reduce_motion_label": PackedStringArray(),
		"reduce_flashing_label": PackedStringArray(),
		"percent_format": PackedStringArray(["percent"]),
		"muted_label": PackedStringArray(),
		"defaults_button": PackedStringArray(),
		"close_button": PackedStringArray(),
		"defaults_question": PackedStringArray(),
		"defaults_confirm_button": PackedStringArray(),
		"defaults_cancel_button": PackedStringArray(),
		"controls_section_title": PackedStringArray(),
		"controls_hint": PackedStringArray(),
		"save_failed_text": PackedStringArray(),
		"open_button": PackedStringArray(),
		"pause_menu_button": PackedStringArray(),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	problems.append_array(
		ConfigChecks.find_range_problems("step_percent", float(step_percent), 1.0, 100.0)
	)
	for size_name: String in [
		"slider_width_px", "slider_height_px", "percent_label_width_px", "name_label_width_px"
	]:
		if int(get(size_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, int(get(size_name))]
			)
	if preview_min_interval_ms < 0:
		problems.append(
			"preview_min_interval_ms muss mindestens 0 sein (ist %d)." % preview_min_interval_ms
		)
	return problems


## Die Beschriftung des Reglers für diesen Kanal.
func get_bus_label(bus_id: AudioBus.Id) -> String:
	var label := master_label
	match bus_id:
		AudioBus.Id.AMBIENCE:
			label = ambience_label
		AudioBus.Id.SFX:
			label = sfx_label
		AudioBus.Id.UI:
			label = ui_label
	return label
