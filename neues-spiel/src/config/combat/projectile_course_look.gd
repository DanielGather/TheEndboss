class_name ProjectileCourseLook
extends Resource
## Wie man die Geschoss-Runen an der Bahn sieht (PRD Kettenblitz/Pulsschlag 7, Etappe 10): beim
## Abpraller ein Funke am Abprallpunkt, bei der Zielsuche ein gebogener Schweif hinter dem Geschoss.
## Die Farben kommen vom Geschoss (Einschlag- und Schweiffarbe seines Aussehens, also auch in Frost
## oder Blitz); hier stehen nur Maße und Zeiten. Nur Darstellung, kein Spielwert. Eine Instanz in
## `FireballSpriteConfig.course_look`.

## Farbe von Funke und Schweif, wenn das Geschoss kein eigenes Aussehen hat (Sprite statt
## `FireballEffectLookConfig`).
@export var fallback_color: Color = Color(1.0, 0.72, 0.32, 1.0)

@export_group("Abpraller")
## Wie viele Funkenstriche am Abprallpunkt auseinanderfliegen (0 = kein Funke).
@export var spark_count: int = 7
## Länge eines Funkenstrichs in Einheiten am Ende seines Flugs.
@export var spark_length_px: float = 36.0
## Breite eines Funkenstrichs in Einheiten (größer als 0).
@export var spark_width_px: float = 3.5
## Wie lange der Funke zu sehen ist, in Millisekunden (größer als 0).
@export var spark_duration_ms: float = 240.0
## Radius des kurzen Aufblitzens am Abprallpunkt in Einheiten (0 = ohne).
@export var spark_flash_radius_px: float = 26.0
## Deckkraft des Aufblitzens (0 bis 1); mit „Blitzen verringern“ mal `reduced_flash_factor`.
@export var spark_flash_alpha: float = 0.8
## Faktor auf das Aufblitzen mit „Blitzen verringern“ (0 bis 1).
@export var reduced_flash_factor: float = 0.3

@export_group("Zielsuche")
## Wie viele Punkte der Schweif höchstens hat (mindestens 2); mehr = länger.
@export var trail_point_count: int = 18
## Abstand zweier Punkte des Schweifs in Einheiten Flugstrecke (größer als 0).
@export var trail_spacing_px: float = 9.0
## Breite des Schweifs am Geschoss in Einheiten (größer als 0); nach hinten läuft er spitz aus.
@export var trail_width_px: float = 11.0
## Deckkraft des Schweifs am Geschoss (0 bis 1).
@export var trail_alpha: float = 0.75


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if spark_count < 0:
		problems.append("spark_count darf nicht negativ sein (ist %d)." % spark_count)
	problems.append_array(ConfigChecks.find_positive_problems("spark_length_px", spark_length_px))
	problems.append_array(ConfigChecks.find_positive_problems("spark_width_px", spark_width_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("spark_duration_ms", spark_duration_ms)
	)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("spark_flash_radius_px", spark_flash_radius_px)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("spark_flash_alpha", spark_flash_alpha, 0.0, 1.0)
	)
	problems.append_array(
		ConfigChecks.find_range_problems("reduced_flash_factor", reduced_flash_factor, 0.0, 1.0)
	)
	if trail_point_count < 2:
		problems.append("trail_point_count muss mindestens 2 sein (ist %d)." % trail_point_count)
	problems.append_array(ConfigChecks.find_positive_problems("trail_spacing_px", trail_spacing_px))
	problems.append_array(ConfigChecks.find_positive_problems("trail_width_px", trail_width_px))
	problems.append_array(ConfigChecks.find_range_problems("trail_alpha", trail_alpha, 0.0, 1.0))
	return problems
