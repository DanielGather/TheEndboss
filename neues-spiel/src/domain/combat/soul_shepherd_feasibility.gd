class_name SoulShepherdFeasibility
extends RefCounted
## Die Schaffbarkeits-Prüfung des Seelenhirten (PRD Boss3_Seelenhirte, Abschnitt 12): Mit der Figur
## ohne Ausrüstung (`PlayerBaseline`) und dem Spielraum `required_time_margin` muss jedes
## Zeitfenster zu schaffen und jede Mechanik auszuweichen sein. Eine Schusszeit ist Leben / Schaden
## pro Sekunde × Spielraum. Ausgeschaltete Mechaniken werden nicht geprüft. Die Regeln zu
## Skalierung und Heilfaktoren (Anteile zwischen 0 und 1) prüft schon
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


## Die Seele muss in ihrer Flugzeit sterben, das Paar in Flugzeit plus Abstand; ein Spawn-Punkt
## muss immer existieren.
static func _find_soul_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var soul := gameplay.sacrifice_soul
	if not soul.enabled:
		return problems
	var flight_s := (soul.min_spawn_distance - soul.merge_distance) / soul.speed
	var kill_s := _shooting_s(soul.hp, gameplay, baseline)
	if flight_s < kill_s:
		problems.append(
			(
				"sacrifice_soul: Die Opferseele ist nicht tötbar: Flugzeit %.2f s, nötig %.2f s."
				% [flight_s, kill_s]
			)
		)
	var pair_s := flight_s + soul.pair_delay_s
	if soul.pair_in_phase_three and pair_s < 2.0 * kill_s:
		(
			problems
			. append(
				(
					(
						"sacrifice_soul: Das Seelen-Paar ist nicht tötbar: Flugzeit + pair_delay_s %.2f s,"
						+ " nötig %.2f s."
					)
					% [pair_s, 2.0 * kill_s]
				)
			)
		)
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


## Die Anker beider Ernten müssen vor dem Ende des Zaubers fallen, ohne zwischen zwei Schüssen zu
## heilen, und in der Arena stehen.
static func _find_harvest_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var harvest := gameplay.soul_harvest
	if not harvest.enabled:
		return problems
	var names: Array[String] = ["Ernte I", "Ernte II"]
	for index in names.size():
		var anchors_s := _shooting_s(
			harvest.anchor_count[index] * harvest.anchor_hp, gameplay, baseline
		)
		if harvest.cast_s[index] < anchors_s:
			problems.append(
				(
					"soul_harvest: %s: Die Anker sind nicht schaffbar: Zauber %.2f s, nötig %.2f s."
					% [names[index], harvest.cast_s[index], anchors_s]
				)
			)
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


## Der Käfig muss vor dem Einschlag freischießbar und per Blink verlassbar sein.
static func _find_cage_problems(
	gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var cage := gameplay.bone_cage
	if not cage.enabled:
		return problems
	var free_s := _shooting_s(cage.hp, gameplay, baseline)
	if cage.fuse_s < free_s:
		problems.append(
			(
				"bone_cage: Der Käfig ist nicht freischießbar: Zünder %.2f s, nötig %.2f s."
				% [cage.fuse_s, free_s]
			)
		)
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


## So lange braucht die Figur ohne Ausrüstung für so viel Leben, mal Spielraum, in Sekunden.
static func _shooting_s(
	hp: float, gameplay: SoulShepherdGameplayConfig, baseline: PlayerBaseline
) -> float:
	return hp / baseline.damage_per_second * gameplay.required_time_margin
