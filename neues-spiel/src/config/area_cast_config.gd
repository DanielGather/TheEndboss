class_name AreaCastConfig
extends Resource
## Der Flächenzauber eines Boss (neu, ohne Vorbild in TheIdle): Solange der Boss ein Schild hat,
## zaubert er, und wenn der Zauber fertig ist, trifft er die ganze Arena mit tödlichem Schaden (egal
## wie viel Leben die Figur hat, auch während der Unverwundbarkeit). Nur das Brechen des Schilds
## unterbricht ihn. Wann der Boss ein Schild hat, bestimmt die `BossShieldConfig`: zu Beginn
## (`start_shield`) und bei jeder Erneuerung (nach Zeit oder bei Anteilen am Leben,
## `regen_hp_percent_thresholds`) beginnt die Phase von Neuem. Wie oft es sie gibt, ist dort
## einstellbar. Die Anzeige (Zauberleiste, Färbung der Arena) steht bei der `DeathknightConfig`.
## Schaden und Zeit der Spielfigur stehen nicht hier (Regel 9): Wie schnell das Schild bricht,
## bestimmen ihre Charakterwerte.

@export_group("Zauber")
## Zaubert der Boss überhaupt, solange er ein Schild hat? Aus: Das Schild ist nur ein Schild.
@export var is_enabled: bool = true
## So lange dauert der Zauber (Millisekunden) von seinem Beginn bis zum tödlichen Treffer. Er
## beginnt mit dem Schild und fängt nach jeder Unterbrechung (Schild gebrochen) und jeder Erneuerung
## von vorn an. Das Schild muss in dieser Zeit gebrochen werden.
@export var cast_duration_ms: float = 30000.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(cast_duration_ms) or cast_duration_ms <= 0.0:
		problems.append(
			"cast_duration_ms muss endlich und größer als 0 sein (ist %s)." % cast_duration_ms
		)
	return problems
