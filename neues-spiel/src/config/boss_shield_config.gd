class_name BossShieldConfig
extends Resource
## Die Schild-Mechanik eines Boss (neu, ohne Vorbild in TheIdle): ein Schild, das Schaden vor dem
## Leben aufnimmt und sich wieder aufladen kann. Jeder Wert ist einzeln einstellbar; wie sich das
## Schild erneuert, wählt `regen_mode`: gar nicht, nach fester Zeit oder bei einem Anteil am Leben.
## Beide Arten sind vorbereitet, gewählt wird in der Config (Standard: gar nicht). Die Anzeige
## (Leiste über dem Leben) steht beim Boss (`DeathknightConfig.shield_bar`), nicht hier.

## Wie sich ein Schild erneuert.
enum RegenMode {
	## Nie: Ist das Schild zerstört, bleibt es weg.
	NONE,
	## Nach fester Zeit: `regen_delay_ms` nach der Zerstörung kommt es wieder.
	AFTER_TIME,
	## Beim Leben: Fällt das Leben des Boss unter einen Anteil aus `regen_hp_percent_thresholds`,
	## kommt es wieder (jede Schwelle einmal je Kampf).
	AT_HP_PERCENT,
}

@export_group("Stärke")
## Das größte Schild. 0 = der Boss hat kein Schild.
@export var max_shield: float = 50.0
## Das Schild zu Beginn des Kampfes (höchstens `max_shield`).
@export var start_shield: float = 50.0

@export_group("Schaden")
## Geht Schaden über das Schild hinaus (der Treffer zerstört es), trifft der Rest das Leben? Aus:
## Der Rest verfällt, der Treffer, der das Schild zerstört, kostet kein Leben.
@export var overflow_to_life: bool = true

@export_group("Erneuerung")
## Wie das Schild wiederkommt: gar nicht, nach fester Zeit oder bei einem Anteil am Leben.
@export var regen_mode: RegenMode = RegenMode.AT_HP_PERCENT
## Wie viel vom größten Schild eine Erneuerung zurückgibt (1 = ganz voll), nie über `max_shield`.
@export var regen_restore_fraction: float = 1.0

@export_group("Erneuerung nach Zeit")
## Nur bei `AFTER_TIME`: so lange nach der Zerstörung (Millisekunden) dauert es, bis das Schild
## wiederkommt.
@export var regen_delay_ms: float = 10000.0

@export_group("Erneuerung beim Leben")
## Nur bei `AT_HP_PERCENT`: Anteile am vollen Leben in Prozent (0 bis 100), bei denen das Schild
## wiederkommt, sobald das Leben darauf oder darunter fällt. Jede Schwelle wirkt einmal je Kampf.
@export var regen_hp_percent_thresholds: Array[float] = [80.0]


## Hat der Boss überhaupt ein Schild?
func has_shield() -> bool:
	return max_shield > 0.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(max_shield) or max_shield < 0.0:
		problems.append("max_shield muss endlich und mindestens 0 sein (ist %s)." % max_shield)
	if not (start_shield >= 0.0 and start_shield <= max_shield):
		problems.append(
			"start_shield muss zwischen 0 und max_shield liegen (ist %s)." % start_shield
		)
	if not (regen_restore_fraction > 0.0 and regen_restore_fraction <= 1.0):
		problems.append(
			(
				"regen_restore_fraction muss größer als 0 und höchstens 1 sein (ist %s)."
				% regen_restore_fraction
			)
		)
	if not is_finite(regen_delay_ms) or regen_delay_ms <= 0.0:
		problems.append(
			"regen_delay_ms muss endlich und größer als 0 sein (ist %s)." % regen_delay_ms
		)
	problems.append_array(_find_threshold_problems())
	return problems


func _find_threshold_problems() -> Array[String]:
	var problems: Array[String] = []
	if regen_mode == RegenMode.AT_HP_PERCENT and regen_hp_percent_thresholds.is_empty():
		problems.append("regen_hp_percent_thresholds darf bei AT_HP_PERCENT nicht leer sein.")
	var seen_thresholds: Dictionary[float, bool] = {}
	for threshold in regen_hp_percent_thresholds:
		if not (threshold > 0.0 and threshold <= 100.0):
			problems.append(
				(
					"regen_hp_percent_thresholds: %s muss größer als 0 und höchstens 100 sein."
					% threshold
				)
			)
		if seen_thresholds.has(threshold):
			problems.append("regen_hp_percent_thresholds: %s steht doppelt." % threshold)
		seen_thresholds[threshold] = true
	return problems
