class_name MirrorImageEffectDef
extends ArtworkEffectDef
## Spiegelbild (PRD Schmiede-Kunstwerke 3, Runde 3): Beim Blink bleibt an der alten Stelle eine
## Weile ein Abbild stehen, das jeden Feuerball der Figur mit einem Anteil des Schadens auf
## denselben Zielpunkt mitschießt (Krit wie beim Original, Regel 9). Wirkt mit Blink im
## Dungeon und im Boss-Kampf (Blink im Dungeon seit 15.11.2026). Platzhalter: {duration_s},
## {damage_percent}.

@export_group("Abbild")
## So lange bleibt das Abbild stehen, in Millisekunden (größer als 0). Beispiel: 3000.
@export var duration_ms: float = 3000.0
## Schaden seiner Feuerbälle in Prozent des Schadens der Figur (größer als 0). Beispiel: 50.
@export var damage_percent: float = 50.0

@export_group("Optik")
## Das Aussehen der Figur, von der das Abbild eine Kopie ist (Pflicht; Wunsch von Daniel vom
## 15.11.2026: eine echte Kopie statt eines Glühens).
@export var figure_look: WizardSpriteConfig
## So groß ist das Abbild im Verhältnis zur Figur (größer als 0). Beispiel: 0,7.
@export var figure_scale: float = 0.7
## Tönung und Deckkraft des Abbilds (weiß = die echten Farben der Figur).
@export var figure_tint: Color = Color(1.0, 1.0, 1.0, 0.8)
## Am Ende seiner Zeit verblasst es; dieser Anteil der Dauer ist das Verblassen (größer als 0,
## höchstens 1). Beispiel: 0,3.
@export var fade_out_share: float = 0.3
## Farbe des Glühens unter dem Abbild.
@export var image_color: Color = Color(1.0, 0.75, 0.45, 0.35)
## Radius des Glühens in Pixeln (größer als 0). Beispiel: 40.
@export var image_radius: float = 40.0


## Hängt am Geschoss: wirkt nur mit dem Feuerball (PRD Kettenblitz/Pulsschlag 4.4).
func needs_projectile() -> bool:
	return true


func get_placeholder_values() -> Dictionary[String, String]:
	return {
		"duration_s": UpgradeStrengthTexts.format_number(duration_ms / 1000.0),
		"damage_percent": UpgradeStrengthTexts.format_number(damage_percent),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["duration_s", "damage_percent"])


func validate() -> Array[String]:
	var problems := validate_base()
	for value_name: String in ["duration_ms", "damage_percent", "image_radius", "figure_scale"]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_positive_problems(value_name, value))
	problems.append_array(
		ConfigChecks.find_range_problems("fade_out_share", fade_out_share, 0.0, 1.0)
	)
	if fade_out_share <= 0.0:
		problems.append("fade_out_share muss größer als 0 sein (ist %s)." % fade_out_share)
	if figure_look == null:
		problems.append("figure_look fehlt (das Aussehen der Figur für das Abbild).")
	return problems
