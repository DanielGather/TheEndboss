class_name DeathknightFeasibility
extends RefCounted
## Die Ausweich-Prüfung des Deathknight (PRD Boss2_Deathknight 3.4, wie beim Seelenhirten): Mit der
## Figur ohne Ausrüstung (`PlayerBaseline`) muss jede Mechanik auszuweichen sein. Ob ihr Schaden
## reicht, prüft sie nicht (Daniel 19.11.2026: Bosse dürfen nur mit Ausrüstung schaffbar sein).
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
	var grip := config.death_grip
	var strike_reach := grip.strike_radius + baseline.player_radius
	if grip.enabled and not baseline.blink_distance > strike_reach:
		problems.append(
			(
				(
					"death_grip: Der Todesstoß ist nicht per Blink zu verlassen: strike_radius +"
					+ " Figur (%s) ist nicht kleiner als die Sprungweite (%s)."
				)
				% [strike_reach, baseline.blink_distance]
			)
		)
	var nova := config.frost_nova
	var leave_speed := (nova.radius + baseline.player_radius) / nova.warning_s
	if nova.enabled and not leave_speed < baseline.move_speed:
		problems.append(
			(
				(
					"frost_nova: Die Frostnova ist nicht zu verlassen: (radius + Figur) / warning_s"
					+ " = %.2f ist nicht kleiner als das Tempo %.2f."
				)
				% [leave_speed, baseline.move_speed]
			)
		)
	return problems
