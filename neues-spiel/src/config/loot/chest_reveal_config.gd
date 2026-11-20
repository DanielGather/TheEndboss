class_name ChestRevealConfig
extends Resource
## Das Öffnen der Truhen im Ergebnisfenster (PRD_Beute_Fortschrittskette 8.3): Die eingesammelten
## Truhen stehen in einer Reihe, jede wackelt, springt auf, und ihr Inhalt erscheint darunter; dann
## die nächste. Gold wackelt länger. Klick oder Leertaste öffnet alle übrigen sofort. Nur
## Darstellung: Die Beute ist vorher gebucht (8.4).

@export_group("Bild")
## Bild der Truhe im Ergebnisfenster: das Original groß, als Ausschnitt ohne den fast durchsichtigen
## Schein-Rand des Bildes (sonst wirkt die Truhe nur halb so groß).
@export var texture: Texture2D
## Größe des Bildes in Pixeln der Basisauflösung (1920 × 1080).
@export var image_size_px: float = 128.0
## Radius des Leuchtens hinter der Truhe (Farbe der Stufe aus `ChestPickupConfig`), in Pixeln.
@export var glow_radius_px: float = 95.0
## Größe der Item-Symbole im Inhalt unter einer Truhe (kleiner als in der Beuteliste, damit das
## Fenster nicht zu hoch wird; der Inhalt steht dort ohnehin noch einmal).
@export var content_icon_size_px: int = 32

@export_group("Ablauf")
## So lange wackelt eine Bronze- oder Silber-Truhe, bevor sie aufspringt (Sekunden).
@export var shake_s: float = 0.5
## So lange wackelt eine Gold-Truhe (Sekunden).
@export var gold_shake_s: float = 0.9
## Ausschlag des Wackelns in Grad.
@export var shake_angle_deg: float = 8.0
## Dauer eines Ausschlags beim Wackeln (Sekunden); die Wackelzeit teilt sich in so lange Schwünge.
@export var shake_swing_s: float = 0.06
## So lange dauert das Aufspringen (Sekunden).
@export var open_s: float = 0.25
## So groß wird die Truhe beim Aufspringen kurz (1 = gleich).
@export var open_scale: float = 1.2
## Pause bis zur nächsten Truhe (Sekunden).
@export var delay_between_s: float = 0.3

@export_group("Texte")
## Zeile über den Truhen; Platzhalter `{collected}` (eingesammelt) und `{lost}` (verloren).
@export var summary_format: String = "Truhen: {collected} eingesammelt, {lost} verloren"
## Hinweis, solange noch Truhen geöffnet werden.
@export var skip_hint_text: String = "Klick oder Leertaste: alle sofort öffnen"


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"image_size_px", "open_scale", "shake_swing_s", "content_icon_size_px"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"glow_radius_px", "shake_s", "gold_shake_s", "shake_angle_deg", "open_s", "delay_between_s"
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"summary_format", summary_format, PackedStringArray(["collected", "lost"])
		)
	)
	if skip_hint_text.strip_edges().is_empty():
		problems.append("skip_hint_text darf nicht leer sein.")
	return problems
