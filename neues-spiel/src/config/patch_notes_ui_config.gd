class_name PatchNotesUiConfig
extends Resource
## Texte und Maße des Patchnotes-Dialogs (`PatchNotesDialog`; neu, ohne Vorbild in der Referenz).
## Die Vorlagen haben benannte Platzhalter in geschweiften Klammern (`{version}`); `validate()`
## prüft, dass jeder da ist.

@export_group("Texte")
## Überschrift nach einem Update; Platzhalter `{version}` (die neue Version).
@export var update_title_format: String = "Neu in Version {version}"
## Überschrift, wenn der Spieler alle Patchnotes öffnet.
@export var all_title: String = "Patchnotes"
## Knopf unten rechts in der Hauptszene, der alle Patchnotes öffnet.
@export var open_button: String = "Patchnotes"
## Knopf, der den Dialog schließt.
@export var close_button: String = "OK"
## Text, wenn es keine Patchnotes gibt (Datei fehlt oder ist leer).
@export var empty_text: String = "Keine Patchnotes vorhanden."
## Überschrift eines Abschnitts; Platzhalter `{version}` und `{date}`.
@export var entry_heading_format: String = "Version {version} – {date}"
## Überschrift der neuesten Version (oben, in Akzentfarbe); Platzhalter `{heading}` (die
## Überschrift aus `entry_heading_format`). PRD GUI-Untermenüs P18.
@export var newest_heading_format: String = "{heading} · Neueste Version"

@export_group("Maße")
## Breite der Textfläche in Pixeln der Basisauflösung (1920 x 1080).
@export var text_width_px: int = 720
## Höhe der Textfläche in Pixeln der Basisauflösung; ist der Text länger, scrollt er.
@export var text_height_px: int = 560
## Schriftgröße der Abschnitts-Überschriften in Pixeln der Basisauflösung.
@export var heading_font_size_px: int = 26
## Pixel, um die Pfeil hoch/runter den Text scrollt (Bild-auf/-ab: eine sichtbare Höhe).
@export var scroll_step_px: int = 48


## Prüft sich selbst (Regel 8). Leere Liste = gültig: jeder Text ist gesetzt, jede Vorlage hat ihre
## Platzhalter, die Maße sind positiv.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"update_title_format": PackedStringArray(["version"]),
		"all_title": PackedStringArray(),
		"open_button": PackedStringArray(),
		"close_button": PackedStringArray(),
		"empty_text": PackedStringArray(),
		"entry_heading_format": PackedStringArray(["version", "date"]),
		"newest_heading_format": PackedStringArray(["heading"]),
	}
	for property_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), templates[property_name]
			)
		)
	for size_name: String in [
		"text_width_px", "text_height_px", "heading_font_size_px", "scroll_step_px"
	]:
		if int(get(size_name)) <= 0:
			problems.append(
				"%s muss größer als 0 sein (ist %d)." % [size_name, int(get(size_name))]
			)
	return problems
