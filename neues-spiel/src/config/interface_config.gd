class_name InterfaceConfig
extends Resource
## Wie groß die Oberfläche ist und wie sie sich bewegt (PRD UI-Überarbeitung 3; neu, ohne Vorbild in
## TheIdle). Die UI-Größe wirkt als Maßstab des Fensters (`Window.content_scale_factor`, gesetzt
## von der Hauptszene über den `DisplayAdapter`) auf alles, was die Oberfläche zeichnet: Menüs,
## Fenster, Tooltips und das HUD im Lauf. Die Spielwelt bleibt gleich groß, weil Dungeon und Arena
## ihre Kamera an die sichtbare Fläche anpassen.

@export_group("Größe")
## Maßstab der Oberfläche bei 100 % UI-Größe, gemessen an der Basisauflösung 1920 x 1080. 0,8 heißt:
## alles 20 % kleiner als vor der UI-Überarbeitung (Wunsch von Daniel, 21.11.2026). Größer als 0.
@export var base_content_scale: float = 0.8
## Kleinste UI-Größe, die der Regler erlaubt, in Prozent (mindestens 1).
@export var min_percent: int = 75
## Größte UI-Größe, die der Regler erlaubt, in Prozent. 125 % entspricht bei einem Maßstab von 0,8
## der Größe vor der Überarbeitung.
@export var max_percent: int = 130
## Schrittweite des Reglers in Prozent (mindestens 1).
@export var step_percent: int = 5
## UI-Größe beim ersten Start und nach „Standard“, in Prozent.
@export var default_percent: int = 100

@export_group("Bewegung")
## Zeiten und Wege der Animationen (Fenster, später Kacheln, Seiten, Zahlen).
@export var motion: UiMotionConfig
## „Animationen reduzieren“ beim ersten Start und nach „Standard“.
@export var default_reduce_motion: bool = false
## „Blitzen verringern“ beim ersten Start und nach „Standard“ (PRD Elemente und Zustände 6.5).
@export var default_reduce_flashing: bool = false


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(base_content_scale) or base_content_scale <= 0.0:
		problems.append("base_content_scale muss größer als 0 sein (ist %s)." % base_content_scale)
	if step_percent < 1:
		problems.append("step_percent muss mindestens 1 sein (ist %d)." % step_percent)
	if min_percent < 1:
		problems.append("min_percent muss mindestens 1 sein (ist %d)." % min_percent)
	if max_percent < min_percent:
		problems.append(
			(
				"max_percent (%d) darf nicht unter min_percent (%d) liegen."
				% [max_percent, min_percent]
			)
		)
	if default_percent < min_percent or default_percent > max_percent:
		problems.append(
			(
				"default_percent muss zwischen min_percent und max_percent liegen (ist %d)."
				% default_percent
			)
		)
	if motion == null:
		problems.append("motion fehlt.")
	else:
		for motion_problem: String in motion.validate():
			problems.append("motion: %s" % motion_problem)
	return problems


## `percent` auf die Schrittweite gerundet und in die Grenzen geklemmt.
func clamp_percent(percent: int) -> int:
	return clampi(snappedi(percent, step_percent), min_percent, max_percent)


## Der Maßstab des Fensters für diese UI-Größe (in die Grenzen geklemmt).
func compute_content_scale(percent: int) -> float:
	return base_content_scale * clamp_percent(percent) / 100.0


## Die UI-Größe des ersten Starts und des Knopfes „Standard“.
func create_default_settings() -> UiSettings:
	return UiSettings.create(default_percent, self, default_reduce_motion, default_reduce_flashing)
