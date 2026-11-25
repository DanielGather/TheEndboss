class_name ArchivistFeasibility
extends RefCounted
## Ist der Archivar mit der Figur ohne Ausrüstung schaffbar (PRD Boss4_Archivar, Abschnitt 12)? Neun
## Regeln mit dem höchsten Tempo-Faktor aller Stufen. Reine Funktionen.


## Die verletzten Regeln; leer = schaffbar.
static func find_problems(
	config: ArchivistGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_rune_problems(config, baseline))
	problems.append_array(_find_hit_window_problems(config, baseline))
	problems.append_array(_find_escape_problems(config, baseline))
	problems.append_array(_find_darkness_problems(config, baseline))
	problems.append_array(_find_floor_problems(config))
	return problems


## Regeln 1 und 2: Wellenabstand und Weg zum ersten Feld.
static func _find_rune_problems(
	config: ArchivistGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var limits := config.feasibility
	var runes := config.rune_sequence
	var field_size := runes.field_tiles * config.tile_size
	for index in runes.phases.size():
		var phase := runes.phases[index]
		var step := phase.max_step_fields * field_size * sqrt(2.0)
		if (
			phase.wave_gap_s / limits.max_speed_factor
			< (step / baseline.move_speed * limits.step_reserve)
		):
			problems.append("Runenfolge %d: Der Abstand der Wellen ist zu kurz." % (index + 1))
		var time_s := (
			(runes.announce_s + phase.length * phase.light_s + runes.gather_s)
			/ limits.max_speed_factor
		)
		var grid := Rect2(
			Vector2(phase.origin_tile) * config.tile_size,
			Vector2.ONE * field_size * phase.grid_size
		)
		var centers := grid.grow(-field_size / 2.0)
		if time_s * baseline.move_speed < _get_farthest(baseline.arena_size, centers):
			problems.append("Runenfolge %d: Das erste Feld ist zu weit." % (index + 1))
	return problems


## Der weiteste Weg von einer Ecke der Arena zu einer Ecke dieses Rechtecks.
static func _get_farthest(arena_size: Vector2, area: Rect2) -> float:
	return (
		Vector2(
			maxf(area.end.x, arena_size.x - area.position.x),
			maxf(area.end.y, arena_size.y - area.position.y)
		)
		. length()
	)


## Regeln 3 und 4: Siegel und Kristalle.
static func _find_hit_window_problems(
	config: ArchivistGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var limits := config.feasibility
	var seal_count := config.seals.tiles.size()
	var seal_s := (
		config.seals.hits * seal_count * baseline.fireball_cooldown_s
		+ seal_count * limits.seal_walk_s
	)
	if seal_s > config.timeline.seals_limit_s / limits.max_speed_factor:
		problems.append("Siegel: Das Zeitlimit ist zu kurz.")
	var crystal_s := (
		config.sigil.hits * baseline.fireball_cooldown_s
		+ baseline.arena_size.length() / baseline.move_speed
	)
	if crystal_s > config.sigil.window_s / limits.max_speed_factor:
		problems.append("Kristalle: Das Zeitfenster ist zu kurz.")
	return problems


## Regeln 5 und 6: Korridor und Labyrinth. Der längste erlaubte Weg ist `max_path_share` mal
## Zeitlimit mal Lauftempo; er muss auch bei höchstem Tempo-Faktor zu schaffen sein.
static func _find_escape_problems(
	config: ArchivistGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var limits := config.feasibility
	if (
		config.corridor.scroll_speed * limits.max_speed_factor
		>= (baseline.move_speed * limits.corridor_speed_share)
	):
		problems.append("Korridor: Die Kamera ist zu schnell.")
	if config.maze.max_path_share > 1.0 / limits.max_speed_factor:
		problems.append("Labyrinth: Der längste Weg ist zu lang.")
	for tuning in config.tier_tuning:
		if (
			tuning.maze_beam_speed * limits.max_speed_factor
			>= (baseline.move_speed * limits.beam_speed_share)
		):
			problems.append("Labyrinth: Der Suchstrahl ist zu schnell.")
			break
	return problems


## Regeln 7 und 8: Lichtradius und Schaden in Phase 3. Regel 7 prüft den Lichtkreis der Stufe 1
## (Stufe 4 verfehlt sie mit den Startwerten des PRD, Frage an Daniel).
static func _find_darkness_problems(
	config: ArchivistGameplayConfig, baseline: PlayerBaseline
) -> Array[String]:
	var problems: Array[String] = []
	var limits := config.feasibility
	var bolt_speed := config.bolt.darkness.speed_px_per_sec * limits.max_speed_factor
	if config.tier_tuning[0].light_radius / bolt_speed < limits.min_light_reaction_s:
		problems.append("Dunkelheit: Der Lichtkreis ist zu klein.")
	var phase_three_s := config.timeline.get_phase_duration_s(ArchivistPhase.Phase.DARKNESS)
	if (
		config.life.phase_floors[1] * config.life.max_hp
		> (baseline.damage_per_second * limits.phase_three_uptime * phase_three_s)
	):
		problems.append("Phase 3: Das Leben reicht weiter als der Grundschaden.")
	return problems


## Regel 9: Abgrund und heile Runenfelder in Phase 2 (im Mittel, nicht im schlimmsten Fall).
static func _find_floor_problems(config: ArchivistGameplayConfig) -> Array[String]:
	var problems: Array[String] = []
	var limits := config.feasibility
	var void_share := config.floor_collapse.max_void_share
	if void_share > limits.max_void_share:
		problems.append("Zerbrechende Arena: zu viel Abgrund.")
	var runes := config.rune_sequence
	var phase := runes.phases[1]
	var intact := floori(phase.grid_size * phase.grid_size * (1.0 - void_share))
	var missing := maxi(0, runes.min_intact_fields - intact)
	if mini(intact, maxi(runes.min_length, phase.length - missing)) < limits.min_rune_steps:
		problems.append("Zerbrechende Arena: zu wenig heile Runenfelder.")
	return problems
