class_name DeathknightFeasibility
extends RefCounted
## Die Ausweich-Prüfung des Deathknight (PRD Boss2_Deathknight, wie beim Seelenhirten): Mit der
## Figur ohne Ausrüstung (`PlayerBaseline`) muss jede Mechanik auszuweichen sein. Ob ihr Schaden
## reicht, prüft sie nicht (Daniel 19.11.2026: Bosse dürfen nur mit Ausrüstung schaffbar sein).
## Dem Todesgriff weicht man nicht aus, man entkommt ihm (Blink oder Kette zerstören); er wird nicht
## geprüft. Ausgeschaltete Mechaniken werden nicht geprüft. Erwartet eine gültige Config
## (`validate()` leer).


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
	return problems


## Der längste Weg bis in den freien Kreis: Er liegt in einer Ecke seines Bereichs, die Figur in der
## gegenüberliegenden Ecke der Arena; sie muss bis in den Kreis (ihre Mitte darin).
static func _get_worst_nova_way(nova: FrostNovaConfig, arena_size: Vector2) -> float:
	var radius := nova.get_safe_radius(arena_size)
	return (arena_size - Vector2(radius, radius)).length() - radius
