class_name RuneCorruptionUiConfig
extends Resource
## Das Fenster „Schwarzglut“ beim Juwelier (PRD Barriere/Schwarzglut/Verderben 6.1, 6.7, Etappe 9):
## Texte der Reiter „Verderben“ und „Zerlegen“, das Schauspiel des Verderbens je Ausgang, der Rahmen
## der verderbten Runen im Lager und im Stab und das Zeichen eines ausgefallenen Wurfs (Instabil).
## Zeiten in Sekunden echter Zeit. Mit „Animationen reduzieren“ zeigt das Schauspiel sofort das
## Ergebnis, die Risse im Rahmen glimmen nicht.

@export_group("Fenster")
## Text des Knopfs im Juwelier, der das Fenster öffnet.
@export var open_button_text: String = "Schwarzglut…"
## Titel des Fensters.
@export var title: String = "Schwarzglut"
## Akzentfarbe des Fensters (Regel 14): Linie unter dem Kopf und Strich unter dem Reiter. Ein
## helleres Glutrot als die Schwarzglut selbst, damit sie auf dem dunklen Grund sichtbar ist.
@export var accent_color: Color = Color(0.95, 0.32, 0.36)
## Beschriftung des Reiters „Verderben“.
@export var corrupt_tab_text: String = "Verderben"
## Beschriftung des Reiters „Zerlegen“.
@export var dismantle_tab_text: String = "Zerlegen"
## Überschrift der Liste links.
@export var list_heading: String = "Runen im Lager"
## Eine Zeile der Liste: {name} (mit Stufe) und {count}.
@export var list_row_format: String = "{name} ×{count}"
## Höhe einer Zeile der Liste in Pixeln (mindestens 32).
@export var list_row_height_px: float = 52.0
## Kantenlänge der Rune auf der Bühne rechts in Pixeln (mindestens 48).
@export var stage_size_px: float = 140.0
## Leere Liste beim Verderben: was zu tun ist.
@export_multiline var empty_corrupt_text: String = (
	"Keine Unterstützungs-Rune im Lager. Runen fallen im Dungeon und beim Boss, "
	+ "der Händler verkauft sie."
)
## Leere Liste beim Zerlegen.
@export_multiline var empty_dismantle_text: String = (
	"Keine Unterstützungs-Rune im Lager. " + "Zerlegen lässt sich eine Rune ab Stufe {level}."
)
## Hinter einer Rune, die sich (noch) nicht zerlegen lässt: {level} = Mindeststufe.
@export var too_low_suffix_format: String = " (ab Stufe {level})"
## Ohne Wahl: Hinweis über dem Hauptknopf.
@export var choose_rune_text: String = "Wähle links eine Rune."
## Schwarzglut im Besitz und Kosten des Verderbens: {have}, {cost}.
@export var ember_line_format: String = "Schwarzglut im Lager: {have} · Verderben kostet {cost}"
## Was das Zerlegen bringt: {quantity}, {have} (Schwarzglut im Lager).
@export
var dismantle_line_format: String = "Wird zu {quantity} Schwarzglut. Schwarzglut im Lager: {have}"
## Überschrift der Chancen.
@export var chances_heading: String = "Mögliche Ausgänge"
## Eine Zeile der Chancen: {chance} (Prozent) und {outcome}.
@export var chance_line_format: String = "{chance} %  {outcome}"
## Der Ausgang „Zusatzbonus“: {count} = Zahl der Boni.
@export var bonus_outcome_format: String = "Zusatzbonus – einer von {count} Boni"
## Der Ausgang „Überladen“: {max} = höchste Stufe als Item.
@export var overload_outcome_format: String = "Überladen – eine Stufe höher (bis Stufe {max})"
## Der Ausgang „Umformung“.
@export var transform_outcome_text: String = "Umformung – eine andere Rune derselben Stufe"
## Der Ausgang „Nichts“.
@export var nothing_outcome_text: String = "Nichts – nur verderbt"
## Der Ausgang „Zerbricht“.
@export var shatter_outcome_text: String = "Zerbricht – die Rune ist weg"
## Warnung über dem Hauptknopf beim Verderben.
@export var irreversible_text: String = "Das lässt sich nicht rückgängig machen."
## Hauptknopf „Verderben“: {cost}.
@export var corrupt_button_format: String = "Verderben · {cost} Schwarzglut"
## Hauptknopf „Zerlegen“: {quantity}.
@export var dismantle_button_format: String = "Zerlegen · ergibt {quantity} Schwarzglut"
## Rückfrage vor dem Verderben: {rune}, {shatter} (Chance zu zerbrechen in Prozent).
@export var corrupt_confirm_format: String = (
	"{rune} verderben? Mit {shatter} % zerbricht sie. " + "Das lässt sich nicht rückgängig machen."
)
## Rückfrage vor dem Zerlegen: {rune}, {quantity}.
@export
var dismantle_confirm_format: String = "{rune} zerlegen? " + "Sie wird zu {quantity} Schwarzglut."
## Knopf der Rückfrage zum Verderben.
@export var confirm_corrupt_text: String = "Verderben"
## Knopf der Rückfrage zum Zerlegen.
@export var confirm_dismantle_text: String = "Zerlegen"
## Knopf, der die Rückfrage verwirft.
@export var cancel_text: String = "Abbrechen"
## Die Stufe unter der Rune auf der Bühne: {level}.
@export var stage_level_format: String = "Stufe {level}"
## Hinweis, solange das Schauspiel läuft.
@export var skip_hint_text: String = "Klick auf die Rune oder Esc: überspringen"

@export_group("Ergebnis")
## Ergebnis „Zusatzbonus“: {bonus} (Name) und {text} (seine Wirkung).
@export var result_bonus_format: String = "Zusatzbonus: {bonus}\n{text}"
## Ergebnis „Überladen“: {level}.
@export var result_overload_format: String = "Überladen: jetzt Stufe {level}"
## Ergebnis „Umformung“: {rune} (Name der neuen Rune).
@export var result_transform_format: String = "Umgeformt: jetzt {rune}"
## Ergebnis „Nichts“.
@export var result_nothing_text: String = "Nichts – die Rune ist nur verderbt."
## Ergebnis „Zerbricht“.
@export var result_shatter_text: String = "Zerbrochen – die Rune ist weg."
## Ergebnis des Zerlegens: {quantity}.
@export var result_dismantle_format: String = "+{quantity} Schwarzglut"

@export_group("Schauspiel")
## So lange fließt die Schwarzglut in die Rune, in Sekunden (größer als 0).
@export var inflow_s: float = 0.6
## So lange laufen die Risse über das Runenbild, in Sekunden (größer als 0).
@export var crack_s: float = 0.55
## So lange pulsiert das Bild, in Sekunden (größer als 0).
@export var pulse_s: float = 0.35
## So lange dauert das Ende je Ausgang, in Sekunden (größer als 0).
@export var finale_s: float = 0.6
## So weit wächst das Bild beim Pulsieren (Faktor, mindestens 1).
@export var pulse_scale: float = 1.08
## So viele Glutfunken fließen in die Rune (mindestens 1).
@export var inflow_spark_count: int = 14
## Farbe der fließenden Schwarzglut und der Risse, bevor sich der Ausgang zeigt.
@export var ember_color: Color = Color(0.95, 0.22, 0.2)
## Weißes Aufglühen beim Überladen (mit „Blitzen verringern“ gedämpft).
@export var overload_glow_color: Color = Color(1.0, 0.97, 0.9)
## Farbe der erloschenen Glut beim Ausgang „Nichts“.
@export var ash_color: Color = Color(0.42, 0.4, 0.4)
## So viele Scherben fallen beim Zerbrechen (mindestens 3).
@export var shard_count: int = 12
## So weit fallen die Scherben, in Pixeln (mindestens 0): weiter als die Bühne, aus dem Fenster.
@export var shard_fall_px: float = 420.0

@export_group("Rahmen")
## Rand der verderbten Rune im Lager und im Stab (Dunkelkarmesin wie die Schwarzglut).
@export var frame_color: Color = Color(0.55, 0.06, 0.13)
## Breite des Rands als Anteil der Kantenlänge (über 0, höchstens 0,2).
@export var frame_width_share: float = 0.07
## Farbe der glimmenden Risse am Rand.
@export var crack_color: Color = Color(1.0, 0.36, 0.26)
## So lange dauert ein Glimmen (hell, dunkel, hell), in Sekunden (größer als 0).
@export var glimmer_cycle_s: float = 2.6
## So hell glimmen die Risse am dunkelsten Punkt (0 bis 1).
@export var glimmer_low: float = 0.35
## Innerer Anteil des Bilds ohne Risse (0 bis 1): Die Risse bleiben am Rand, das Runenbild lesbar.
@export var crack_clear_share: float = 0.55
## Größe des Bonus-Zeichens unten rechts als Anteil der Kantenlänge (über 0, höchstens 0,6).
@export var badge_share: float = 0.36
## Umriss des Bonus-Zeichens (dunkel, damit es auf jedem Bild steht).
@export var badge_outline_color: Color = Color(0.05, 0.03, 0.04)

@export_group("Verpuffen")
## So lange verpufft ein ausgefallener Wurf (Instabil) an der Stabspitze, in Sekunden (über 0).
@export var fizzle_duration_s: float = 0.5
## So weit breitet sich das Verpuffen aus, in Pixeln (über 0).
@export var fizzle_radius_px: float = 30.0
## Farbe des Verpuffens (Rauch mit Funken).
@export var fizzle_color: Color = Color(0.72, 0.55, 0.95, 0.9)
## So viele Funken sprühen beim Verpuffen (mindestens 1).
@export var fizzle_spark_count: int = 7


## Die ganze Dauer des Schauspiels in Sekunden.
func get_show_duration_s() -> float:
	return inflow_s + crack_s + pulse_s + finale_s


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for duration_name: String in [
		"inflow_s", "crack_s", "pulse_s", "finale_s", "glimmer_cycle_s", "fizzle_duration_s"
	]:
		var duration_s := float(get(duration_name))
		if not is_finite(duration_s) or duration_s <= 0.0:
			problems.append("%s muss größer als 0 sein (ist %s)." % [duration_name, duration_s])
	if not is_finite(pulse_scale) or pulse_scale < 1.0:
		problems.append("pulse_scale muss mindestens 1 sein (ist %s)." % pulse_scale)
	for count_name: String in ["inflow_spark_count", "fizzle_spark_count"]:
		if int(get(count_name)) < 1:
			problems.append("%s muss mindestens 1 sein (ist %d)." % [count_name, get(count_name)])
	if shard_count < 3:
		problems.append("shard_count muss mindestens 3 sein (ist %d)." % shard_count)
	if not is_finite(shard_fall_px) or shard_fall_px < 0.0:
		problems.append("shard_fall_px muss mindestens 0 sein (ist %s)." % shard_fall_px)
	if list_row_height_px < 32.0:
		problems.append("list_row_height_px muss mindestens 32 sein (ist %s)." % list_row_height_px)
	if stage_size_px < 48.0:
		problems.append("stage_size_px muss mindestens 48 sein (ist %s)." % stage_size_px)
	problems.append_array(_find_share_problems("frame_width_share", frame_width_share, 0.2))
	problems.append_array(_find_share_problems("badge_share", badge_share, 0.6))
	for share_name: String in ["glimmer_low", "crack_clear_share"]:
		problems.append_array(
			ConfigChecks.find_range_problems(share_name, float(get(share_name)), 0.0, 1.0)
		)
	if not is_finite(fizzle_radius_px) or fizzle_radius_px <= 0.0:
		problems.append("fizzle_radius_px muss größer als 0 sein (ist %s)." % fizzle_radius_px)
	problems.append_array(_find_template_problems())
	return problems


func _find_share_problems(share_name: String, share: float, top: float) -> Array[String]:
	if is_finite(share) and share > 0.0 and share <= top:
		return [] as Array[String]
	var problems: Array[String] = [
		"%s muss über 0 und höchstens %s liegen (ist %s)." % [share_name, top, share]
	]
	return problems


## Jeder Text mit Platzhaltern nennt genau die, die das Fenster einsetzt.
func _find_template_problems() -> Array[String]:
	var problems: Array[String] = []
	var templates: Dictionary[String, PackedStringArray] = {
		"list_row_format": PackedStringArray(["name", "count"]),
		"empty_dismantle_text": PackedStringArray(["level"]),
		"too_low_suffix_format": PackedStringArray(["level"]),
		"ember_line_format": PackedStringArray(["have", "cost"]),
		"dismantle_line_format": PackedStringArray(["quantity", "have"]),
		"chance_line_format": PackedStringArray(["chance", "outcome"]),
		"bonus_outcome_format": PackedStringArray(["count"]),
		"overload_outcome_format": PackedStringArray(["max"]),
		"corrupt_button_format": PackedStringArray(["cost"]),
		"dismantle_button_format": PackedStringArray(["quantity"]),
		"corrupt_confirm_format": PackedStringArray(["rune", "shatter"]),
		"dismantle_confirm_format": PackedStringArray(["rune", "quantity"]),
		"result_bonus_format": PackedStringArray(["bonus", "text"]),
		"result_overload_format": PackedStringArray(["level"]),
		"result_transform_format": PackedStringArray(["rune"]),
		"result_dismantle_format": PackedStringArray(["quantity"]),
		"stage_level_format": PackedStringArray(["level"]),
	}
	for template_name in templates:
		problems.append_array(
			ConfigChecks.find_template_problems(
				template_name, String(get(template_name)), templates[template_name]
			)
		)
	return problems
