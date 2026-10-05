class_name FireballConfig
extends Resource
## Die Zahlen des Feuerballs, die nicht aus den Charakterwerten kommen (FIREBALL_CONFIG in
## fireball.config.ts in TheIdle). Schaden, Krit und Abklingzeit-Verringerung stehen nicht hier:
## Sie kommen aus `GameState.get_final_stats()` (Regel 9: `attack_damage`, `crit_chance`,
## `crit_damage`, `cooldown_reduction`); `base_cooldown_s` ist nur die ungekürzte Basis-Abklingzeit.
## Das Aussehen (Sprites, Größe) steht in der `FireballSpriteConfig`, unabhängig von der Hitbox.

@export_group("Flug")
## Fluggeschwindigkeit in Einheiten pro Sekunde. Referenzwert (projectileSpeed): 700.
@export var projectile_speed: float = 700.0
## Wie weit außerhalb der Arena ein Feuerball noch fliegt, bevor er als verfehlt zählt (Einheiten).
## In fireball.behavior.ts stand der Wert fest im Code (30), hier ist er ein Config-Wert (Regel 8).
@export var arena_exit_margin: float = 30.0

@export_group("Abklingzeit")
## Basis-Abklingzeit in Sekunden zwischen zwei Würfen, vor `cooldown_reduction`. Referenzwert
## (cooldown): 0.5.
@export var base_cooldown_s: float = 0.5

@export_group("Hitbox")
## Radius des Trefferkreises in Arena-Einheiten. Bewusst unabhängig von der sichtbaren Größe des
## Sprites (Regel 8, Kreis-Mathematik der Domain). In der Referenz stand er in
## fireball.visualConfig.ts als `hitboxRadius` 15 mal `scale` 1,5; hier ist es der fertige Wert:
## 22,5.
@export var hit_radius: float = 22.5

@export_group("Nicht benutzt")
## Nachlaufende Partikel (die Vorgabe der Referenz: 8 bis 12). Die Referenz liest den Wert nirgends
## mehr (er gehörte zur alten Partikel-Variante); hier ebenfalls nicht. Referenzwert (trailLength):
## 10.
@export var trail_length: int = 10
## Dauer des Einschlags in Millisekunden. Die Referenz liest den Wert nur in der alten
## Sheet-Variante (`fireball.visuals.ts`, nicht portiert); der Einschlag läuft hier über die Clips
## der `FireballSpriteConfig`. Referenzwert (explosionDurationMs): 180.
@export var explosion_duration_ms: int = 180
## Radius des Einschlags (Einheiten). Wie `explosion_duration_ms` nur von der alten Variante
## gelesen. Referenzwert (explosionRadius): 26.
@export var explosion_radius: float = 26.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(projectile_speed) or projectile_speed <= 0.0:
		problems.append(
			"projectile_speed muss endlich und größer als 0 sein (ist %s)." % projectile_speed
		)
	if not is_finite(arena_exit_margin) or arena_exit_margin < 0.0:
		problems.append(
			"arena_exit_margin muss endlich und mindestens 0 sein (ist %s)." % arena_exit_margin
		)
	if not is_finite(base_cooldown_s) or base_cooldown_s < 0.0:
		problems.append(
			"base_cooldown_s muss endlich und mindestens 0 sein (ist %s)." % base_cooldown_s
		)
	if not is_finite(hit_radius) or hit_radius <= 0.0:
		problems.append("hit_radius muss endlich und größer als 0 sein (ist %s)." % hit_radius)
	if trail_length < 0:
		problems.append("trail_length muss mindestens 0 sein (ist %d)." % trail_length)
	if explosion_duration_ms < 0:
		problems.append(
			"explosion_duration_ms muss mindestens 0 sein (ist %d)." % explosion_duration_ms
		)
	if not is_finite(explosion_radius) or explosion_radius < 0.0:
		problems.append(
			"explosion_radius muss endlich und mindestens 0 sein (ist %s)." % explosion_radius
		)
	return problems
