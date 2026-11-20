class_name ChestPickupConfig
extends Resource
## Die Truhe im Feld (PRD_Beute_Fortschrittskette 8.1a): Sie fällt beim Tod eines Elites oder des
## Schatz-Goblins ins Feld und kommt nie von selbst zur Figur; der Spieler muss hinlaufen. Bild,
## Aufnahme, Lebensdauer, Leuchten je Stufe, Texte und Bewegung.

@export_group("Bild")
## Bild der Truhe im Feld (die verkleinerte Kopie); alle Stufen nutzen dasselbe Bild. Leer = ein
## einfacher Ersatz (Rechteck mit Deckel in der Farbe der Stufe).
@export var texture: Texture2D
## Höhe des Bildes im Feld in Pixeln (zum Vergleich: Item-Symbole sind 24 × 1,5 = 36).
@export var display_size_px: float = 44.0

@export_group("Aufnahme")
## Abstand zur Figur, ab dem die Truhe eingesammelt ist. Sie zieht nie zur Figur.
@export var collect_radius_px: float = 26.0
## An: Magnetismus und andere Aufsammel-Boni wirken nicht auf Truhen (man muss hinlaufen).
@export var ignores_pickup_bonuses: bool = true
## So lange fliegt eine eingesammelte Truhe zum Zähler oben (Sekunden).
@export var collect_fly_s: float = 0.3
## So groß ist sie am Ende des Flugs (1 = gleich groß).
@export var collect_fly_end_scale: float = 0.5

@export_group("Lebensdauer")
## Nach so vielen Sekunden ab der Landung verschwindet eine Truhe; 0 = sie bleibt bis zum Laufende
## (Daniel, 19.11.2026).
@export var lifetime_s: float = 0.0
## In den letzten so vielen Sekunden davor blinkt sie immer schneller.
@export var blink_last_s: float = 5.0
## Dauer eines Blinkens zu Beginn dieser Zeit (Sekunden).
@export var blink_slowest_s: float = 0.4
## Dauer eines Blinkens ganz am Ende (Sekunden).
@export var blink_fastest_s: float = 0.08
## An: Ein Sieg (Zeit abgelaufen) sammelt liegende Truhen von selbst ein. Aus: Sie sind verloren.
@export var auto_collect_on_victory: bool = false

@export_group("Leuchten")
## Leuchtfarbe unter einer Bronze-Truhe und Farbe ihres Textes „Truhe!“.
@export var glow_bronze: Color = Color("cd7f32")
## Dasselbe für Silber.
@export var glow_silver: Color = Color("c8d2dc")
## Dasselbe für Gold.
@export var glow_gold: Color = Color("ffd34d")
## Radius des Leuchtkreises in Pixeln.
@export var glow_radius_px: float = 34.0
## Dauer eines Pulses des Leuchtens (Millisekunden).
@export var glow_pulse_period_ms: float = 1100.0
## Schwächste Stärke des Pulses (0 bis 1).
@export_range(0.0, 1.0, 0.05) var glow_min_strength: float = 0.5
## An: Über Gold-Truhen steht eine schmale Lichtsäule (gut sichtbar im Gewimmel).
@export var gold_light_beam: bool = true
## Breite der Lichtsäule in Pixeln.
@export var beam_width_px: float = 10.0
## Höhe der Lichtsäule über der Truhe in Pixeln.
@export var beam_height_px: float = 140.0
## Deckkraft der Lichtsäule unten (nach oben läuft sie aus).
@export_range(0.0, 1.0, 0.05) var beam_alpha: float = 0.45

@export_group("Texte")
## Steht in der Farbe der Stufe über dem Elite, wenn eine Truhe fällt.
@export var drop_text: String = "Truhe!"
## Steht an der Stelle einer Truhe, die abgelaufen ist (nur mit `lifetime_s` über 0).
@export var lost_text: String = "Truhe verloren"

@export_group("Bewegung")
## Pop-Sprung und Schweben wie bei Items; die Werte des Magnet-Zugs werden ignoriert.
@export var motion: LootMotionConfig


## Die Farbe des Leuchtens und des Textes einer Stufe.
func get_glow_color(tier: ChestTier.Tier) -> Color:
	match tier:
		ChestTier.Tier.SILVER:
			return glow_silver
		ChestTier.Tier.GOLD:
			return glow_gold
	return glow_bronze


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	for positive_name: String in [
		"display_size_px",
		"collect_radius_px",
		"glow_radius_px",
		"glow_pulse_period_ms",
		"blink_slowest_s",
		"blink_fastest_s",
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	for non_negative_name: String in [
		"collect_fly_s",
		"collect_fly_end_scale",
		"lifetime_s",
		"blink_last_s",
		"beam_width_px",
		"beam_height_px",
	]:
		problems.append_array(
			ConfigChecks.find_non_negative_problems(non_negative_name, get(non_negative_name))
		)
	for text_name: String in ["drop_text", "lost_text"]:
		if String(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	if motion == null:
		problems.append("motion fehlt.")
	return problems
