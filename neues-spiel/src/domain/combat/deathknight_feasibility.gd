class_name DeathknightFeasibility
extends RefCounted
## Die Ausweich-Prüfung des Deathknight (PRD Boss2_Deathknight, wie beim Seelenhirten): Mit der
## Figur ohne Ausrüstung (`PlayerBaseline`) muss jede Mechanik auszuweichen sein. Ob ihr Schaden
## reicht, prüft sie nicht (Daniel 19.11.2026: Bosse dürfen nur mit Ausrüstung schaffbar sein).
## Die Frostblitze im Eis müssen auszuweichen sein (zur Seite, ehe der früheste Blitz ankommt), und
## ihr Mindestabstand muss sich in der Arena immer einhalten lassen.
## Dem Todesgriff weicht man nicht aus, man entkommt ihm (Blink oder Kette zerstören); er wird
## nicht geprüft, auch nicht die Fessel der Wut (Glieder zerschießen; der Sturm danach schon).
## Ausgeschaltete Mechaniken werden nicht geprüft. Erwartet eine gültige Config (`validate()` leer).


## Was nicht auszuweichen ist; leere Liste = alles schaffbar.
static func find_problems(config: DeathknightConfig, baseline: PlayerBaseline) -> Array[String]:
	var problems: Array[String] = []
	var charge := config.charge
	var aside_speed := (config.hitbox_radius + baseline.player_radius) / charge.windup_s
	if charge.enabled and not aside_speed < baseline.move_speed:
		problems.append(
			(
				(
					"charge: Der Sturm ist nicht auszuweichen: (hitbox_radius + Figur) / windup_s"
					+ " = %.2f ist nicht kleiner als das Tempo %.2f."
				)
				% [aside_speed, baseline.move_speed]
			)
		)
	var nova := config.frost_nova
	var reach_speed := _get_worst_nova_way(nova, baseline.arena_size) / nova.warning_s
	if nova.enabled and not reach_speed < baseline.move_speed:
		problems.append(
			(
				(
					"frost_nova: Der freie Kreis ist nicht zu erreichen: längster Weg / warning_s"
					+ " = %.2f ist nicht kleiner als das Tempo %.2f."
				)
				% [reach_speed, baseline.move_speed]
			)
		)
	if nova.enabled and nova.bolt_count > 0:
		problems.append_array(_find_bolt_problems(nova, baseline))
	return problems


## Der längste Weg bis in den freien Kreis: Er liegt in einer Ecke seines Bereichs, die Figur in der
## gegenüberliegenden Ecke der Arena; sie muss bis in den Kreis (ihre Mitte darin).
static func _get_worst_nova_way(nova: FrostNovaConfig, arena_size: Vector2) -> float:
	var radius := nova.get_safe_radius(arena_size)
	return (arena_size - Vector2(radius, radius)).length() - radius


## Die Frostblitze: Ein Blitz kommt frühestens nach `bolt_min_spawn_distance` / `bolt_speed` an;
## bis dahin muss die Figur um ihren Radius plus den des Blitzes zur Seite. Der Abstand lässt sich
## nur halten, wenn er höchstens die halbe kürzere Seite der Arena ist (dann liegt der gespiegelte
## Startpunkt weit genug weg).
static func _find_bolt_problems(nova: FrostNovaConfig, baseline: PlayerBaseline) -> Array[String]:
	var problems: Array[String] = []
	var flight_s := nova.bolt_min_spawn_distance / nova.bolt_speed
	var aside_speed := (baseline.player_radius + nova.bolt_radius) / flight_s
	if not aside_speed < baseline.move_speed:
		(
			problems
			. append(
				(
					(
						"frost_nova: Einem Frostblitz ist nicht auszuweichen: (Figur + bolt_radius) /"
						+ " (bolt_min_spawn_distance / bolt_speed) = %.2f ist nicht kleiner als das Tempo"
						+ " %.2f."
					)
					% [aside_speed, baseline.move_speed]
				)
			)
		)
	var half_side := minf(baseline.arena_size.x, baseline.arena_size.y) / 2.0
	if nova.bolt_min_spawn_distance > half_side:
		(
			problems
			. append(
				(
					(
						"frost_nova: bolt_min_spawn_distance %.2f ist größer als die halbe kürzere Seite der"
						+ " Arena %.2f."
					)
					% [nova.bolt_min_spawn_distance, half_side]
				)
			)
		)
	return problems
