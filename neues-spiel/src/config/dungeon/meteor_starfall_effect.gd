class_name MeteorStarfallEffect
extends AbilityUpgradeEffect
## Wandlung des Meteorschauers „Sternenregen“ (PRD Fähigkeiten-Wandlung 4.1, Idee von Daniel): Je
## Schauer fällt ein Raster aus Meteoren über den ganzen sichtbaren Bereich, als Welle von einer
## Seite zur anderen (`StarfallGrid`). Preis: 40 % Schaden je Meteor und 2,4-fache Abklingzeit
## (Daniel, 22.11.2026: zuerst halber Schaden und doppelte Abklingzeit, dann 10 % weniger Schaden
## und 1 s mehr Abklingzeit, 5 s → 6 s bei 2,5 s Grundwert). Faktoren auf die effektiven Werte
## (Regel 9), damit die Abklingzeitverringerung weiter auf den ganzen Wert wirkt.

@export_group("Raster")
## Größe des bedeckten Bereichs um die Figur in Einheiten (etwa der sichtbare Ausschnitt); er
## bleibt in der Welt. Beispiel: (2000, 1150).
@export var cover_size_px: Vector2 = Vector2(2000.0, 1150.0)
## Abstand der Rastermitten als Vielfaches des Meteor-Radius (größer als 0; bis etwa 1,41 ohne
## Lücken). Beispiel: 1,4.
@export var grid_spacing_factor: float = 1.4
## Höchstens so viele Meteore je Schauer (Leistung; mindestens 1). Darüber wird das Raster gröber.
## Beispiel: 80.
@export var max_strikes_per_shower: int = 80
## Zufälliger Versatz jedes Meteors als Anteil des Rasterabstands (0 bis 0,5), damit das Raster
## natürlich wirkt. Beispiel: 0,25.
@export_range(0.0, 0.5, 0.05) var position_jitter_fraction: float = 0.25
## So lange braucht die Welle von einer Seite zur anderen, in Millisekunden (mindestens 0).
## Beispiel: 1000.
@export var sweep_duration_ms: float = 1000.0
## Faktor auf die Deckkraft der Warnkreise (0 bis 1), damit der volle Bildschirm lesbar bleibt.
## Beispiel: 0,5.
@export_range(0.0, 1.0, 0.05) var warning_alpha_multiplier: float = 0.5

@export_group("Preis")
## Faktor auf den Schaden je Meteor (größer als 0, höchstens 1). Beispiel: 0,4.
@export var damage_multiplier: float = 0.4
## Faktor auf die Zeit zwischen zwei Schauern (mindestens 1). Beispiel: 2,4 (aus 2,5 s werden 6 s).
@export var interval_multiplier: float = 2.4


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.meteor_starfall = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_starfall(damage_multiplier, interval_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_positive_problems("grid_spacing_factor", grid_spacing_factor)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("sweep_duration_ms", sweep_duration_ms)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"position_jitter_fraction", position_jitter_fraction, 0.0, 0.5
		)
	)
	if cover_size_px.x <= 0.0 or cover_size_px.y <= 0.0:
		problems.append("cover_size_px muss in beiden Richtungen größer als 0 sein.")
	if max_strikes_per_shower < 1:
		problems.append(
			"max_strikes_per_shower muss mindestens 1 sein (ist %d)." % max_strikes_per_shower
		)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"warning_alpha_multiplier", warning_alpha_multiplier, 0.0, 1.0
		)
	)
	if not is_finite(damage_multiplier) or damage_multiplier <= 0.0 or damage_multiplier > 1.0:
		problems.append(
			"damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % damage_multiplier
		)
	if not is_finite(interval_multiplier) or interval_multiplier < 1.0:
		problems.append(
			"interval_multiplier muss mindestens 1 sein (ist %s)." % interval_multiplier
		)
	return problems
