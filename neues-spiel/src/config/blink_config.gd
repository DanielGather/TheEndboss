class_name BlinkConfig
extends Resource
## Die Zahlen von Blink, der Dodge-Fähigkeit der Spielfigur (BLINK_CONFIG in blink.config.ts in
## TheIdle, PRD_Blink Abschnitt 5): Alle Werte einzeln konfigurierbar. Die tatsächliche Abklingzeit
## kommt aus `cooldown_reduction` (Charakterwert, Regel 9), `base_cooldown_s` ist nur die
## ungekürzte Basis. Die Taste ist die Action `blink` der InputMap (Regel 3), nicht mehr
## `keys: ["Space"]` der Referenz.

@export_group("Abklingzeit")
## Basis-Abklingzeit in Sekunden, vor `cooldown_reduction`, gleiche Konvention wie beim Feuerball.
## Referenzwert (cooldown): 5.
@export var base_cooldown_s: float = 5.0

@export_group("Sprung")
## Wie weit Blink springt, in Arena-Einheiten (in der Referenz "px in der 1600x900 Arena").
## Referenzwert (distance): 250.
@export var distance: float = 250.0

@export_group("Unverwundbarkeit")
## So lange ist die Figur direkt nach dem Sprung unverwundbar (Sekunden), damit Blink auch als
## Ausweichen gegen Treffer im selben Frame taugt. Ein eigener, unabhängiger Wert (nicht aus der
## Kontakt-Unverwundbarkeit abgeleitet). Referenzwert (invulnerabilityDurationSeconds): 0.2.
@export var invulnerability_duration_s: float = 0.2


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(base_cooldown_s) or base_cooldown_s < 0.0:
		problems.append(
			"base_cooldown_s muss endlich und mindestens 0 sein (ist %s)." % base_cooldown_s
		)
	if not is_finite(distance) or distance <= 0.0:
		problems.append("distance muss endlich und größer als 0 sein (ist %s)." % distance)
	if not is_finite(invulnerability_duration_s) or invulnerability_duration_s < 0.0:
		problems.append(
			(
				"invulnerability_duration_s muss endlich und mindestens 0 sein (ist %s)."
				% invulnerability_duration_s
			)
		)
	return problems
