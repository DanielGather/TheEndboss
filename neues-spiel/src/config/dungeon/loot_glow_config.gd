class_name LootGlowConfig
extends Resource
## Das Leuchten gefundener Ausrüstung am Boden (PRD Item-Affixe 4.7): ein weicher, runder Schein in
## der Farbe der Qualität unter dem Stück, der sanft pulsiert („Animationen reduzieren“: ruhig). Die
## Farbe kommt aus der `QualityConfig`. Steht als Sub-Resource in der `ItemDropLootConfig`.

@export_group("Welche Stücke")
## Ab dieser Qualität leuchtet ein Fund; darunter nicht. Normal leuchtet nicht, damit ein Leuchten
## immer „besser als normal“ heißt (Etappe 10, NOTES).
@export var min_quality: ItemQuality.Tier = ItemQuality.Tier.GOOD

@export_group("Form")
## Radius des Scheins in Einheiten, bei normaler Größe des Fundes; deutlich größer als die halbe
## Kante eines Ausrüstungsbilds (`gear_sprite_size_px` / 2), sonst verdeckt das Bild den Schein.
## Beispiel: 50.
@export var radius_px: float = 50.0
## Deckkraft in der Mitte (0 bis 1); der Schein wird additiv gemischt. Beispiel: 0,75.
@export var strength: float = 0.75
## Wie steil der Schein zum Rand hin ausläuft (1 = gleichmäßig, größer = weicher Kern). Beispiel: 2.
@export var falloff_power: float = 2.0

@export_group("Pulsieren")
## Dauer eines Pulses in Sekunden. Beispiel: 1,8.
@export var pulse_period_s: float = 1.8
## So weit schwankt die Deckkraft um ihren Wert, als Anteil (0 bis 1). Beispiel: 0,25.
@export var pulse_amount: float = 0.25


## Leuchtet ein Fund dieser Qualität?
func glows(quality: ItemQuality.Tier) -> bool:
	return quality >= min_quality


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(ConfigChecks.find_range_problems("strength", strength, 0.01, 1.0))
	problems.append_array(ConfigChecks.find_positive_problems("falloff_power", falloff_power))
	problems.append_array(ConfigChecks.find_positive_problems("pulse_period_s", pulse_period_s))
	problems.append_array(ConfigChecks.find_range_problems("pulse_amount", pulse_amount, 0.0, 1.0))
	return problems
