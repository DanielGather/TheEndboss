class_name UnlockedAbilitiesDisplay
extends RefCounted
## Was die freigeschalteten Fähigkeiten eines Laufs zeigen (`UnlockedAbilities`): Im Spiel zeigt es
## die Welt mit ihren Ansichten (`UnlockedAbilityViews`), die Balancing-Simulation zeigt nichts.
## Basisklasse: zeigt nichts.


## Ab jetzt sehen die Formen so aus (`null` = wie ihre Feuer-Config; PRD Karten 11).
func use_form_look(_look: FormElementLook) -> void:
	pass


## Die Wellen der Feuerwelle altern um `delta_ms` (jedes Bild, auch ohne Feuerwelle).
func advance_firewave(_delta_ms: float) -> void:
	pass


## Ein Puls der Feuerwelle.
func show_firewave_pulse(_pulse: AreaPulse) -> void:
	pass


## Der Flammenmantel um `center` mit diesem Radius; `delta_ms` treibt seine Animation.
func show_flame_cloak(_center: Vector2, _radius_px: float, _delta_ms: float) -> void:
	pass


## Der Flammenmantel ist nicht mehr da (vom Feuersturm ersetzt).
func hide_flame_cloak() -> void:
	pass


## Glut an den aufgeheizten Gegnern (Aufheizen): je Stelle eine Stärke von 0 bis 1.
func show_cloak_heat(_positions: Array[Vector2], _levels: Array[float]) -> void:
	pass


## Explosionen der in der Aura Gestorbenen (Leichenzünder) mit diesem Radius.
func show_cloak_explosions(_centers: Array[Vector2], _radius_px: float) -> void:
	pass


## Die Einschlagzonen des Meteorschauers; `warning_alpha_scale` macht die Warnkreise blasser
## (Sternenregen), `warning_tint` färbt sie (Weltenbrand; Alpha 0 = Farbe der Config).
func show_meteor_zones(
	_zones: Array[HazardZone],
	_warning_alpha_scale: float = 1.0,
	_warning_tint: Color = Color(0, 0, 0, 0)
) -> void:
	pass


## Die Lavafelder des Glutkraters.
func show_meteor_lava(_puddles: Array[EmberPuddle]) -> void:
	pass


## Der Wirbel des Feuersturms um `center`: Radius, Ausdehnung des Pulses, das Delta der Animation,
## und ob der Puls in diesem Bild seinen Höhepunkt erreicht hat.
func show_firestorm(
	_center: Vector2, _radius_px: float, _scale_factor: float, _delta_ms: float, _peak: bool
) -> void:
	pass


## Der Feuersturm ist nicht mehr da.
func hide_firestorm() -> void:
	pass
