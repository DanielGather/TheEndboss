class_name SoulShepherdFeasibility
extends RefCounted
## Die Schaffbarkeits-Prüfung des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 12): Mit der Figur
## ohne Ausrüstung (`PlayerBaseline`) muss jede Mechanik auszuweichen sein und jedes Ziel in der
## Arena stehen. Ob ihr Schaden für die Zeitfenster reicht, prüft sie nicht mehr: Der Seelenhirte
## darf nur mit Ausrüstung schaffbar sein (Daniel 19.11.2026). Ausgeschaltete Mechaniken werden
## nicht geprüft. Die Regeln zu Skalierung und Heilfaktoren (Anteile zwischen 0 und 1) prüft schon
## `SoulShepherdScalingConfig.validate()`.
## Erwartet eine gültige Config (`validate()` leer).


## Was nicht schaffbar ist; leere Liste = alles schaffbar.
static func find_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_soul_problems(gameplay, baseline))
	problems.append_array(_find_harvest_problems(gameplay, baseline))
	problems.append_array(_find_cage_problems(gameplay, baseline))
	var flood := gameplay.soul_flood
	if flood.enabled:
		var blink_problem := flood.get_blink_problem(
			baseline.blink_distance, baseline.player_radius
		)
		if blink_problem != "":
			problems.append("soul_flood: %s" % blink_problem)
	var grave := gameplay.grave_field
	var leave_speed := (grave.radius + baseline.player_radius) / grave.warning_s
	if grave.enabled and not leave_speed < baseline.move_speed:
		(
			problems
			. append(
				(
					(
						"grave_field: Das Grabfeld ist nicht verlassbar: (radius + Figur) / warning_s = %.2f"
						+ " ist nicht kleiner als das Tempo %.2f."
					)
					% [leave_speed, baseline.move_speed]
				)
			)
		)
	return problems


## Ein Spawn-Punkt der Opferseele muss immer existieren.
static func _find_soul_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var soul := gameplay.sacrifice_soul
	if not soul.enabled:
		return problems
	var half_width := baseline.arena_size.x / 2.0
	if not soul.min_spawn_distance < half_width:
		problems.append(
			(
				(
					"sacrifice_soul: min_spawn_distance (%s) muss kleiner als die halbe Arenabreite"
					+ " (%s) sein, sonst gibt es nicht immer einen Spawn-Punkt."
				)
				% [soul.min_spawn_distance, half_width]
			)
		)
	return problems


## Die Anker dürfen nicht zwischen zwei Schüssen heilen und müssen in der Arena stehen.
static func _find_harvest_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var harvest := gameplay.soul_harvest
	if not harvest.enabled:
		return problems
	if not harvest.anchor_regen_delay_s > 2.0 * baseline.fireball_cooldown_s:
		problems.append(
			(
				(
					"soul_harvest: anchor_regen_delay_s (%s) muss größer als zwei Abklingzeiten des"
					+ " Feuerballs (%s) sein."
				)
				% [harvest.anchor_regen_delay_s, 2.0 * baseline.fireball_cooldown_s]
			)
		)
	var outer := harvest.anchor_ring_radius + harvest.anchor_hitbox_radius
	var half_height := baseline.arena_size.y / 2.0
	if not outer < half_height:
		(
			problems
			. append(
				(
					(
						"soul_harvest: anchor_ring_radius + anchor_hitbox_radius (%s) muss kleiner als die"
						+ " halbe Arenahöhe (%s) sein."
					)
					% [outer, half_height]
				)
			)
		)
	return problems


## Der Käfig muss per Blink verlassbar sein.
static func _find_cage_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var cage := gameplay.bone_cage
	if not cage.enabled:
		return problems
	var reach := cage.radius + baseline.player_radius
	if not baseline.blink_distance > reach:
		(
			problems
			. append(
				(
					(
						"bone_cage: Der Käfig ist nicht per Blink verlassbar: radius + Figur (%s) ist nicht"
						+ " kleiner als die Sprungweite (%s)."
					)
					% [reach, baseline.blink_distance]
				)
			)
		)
	return problems
