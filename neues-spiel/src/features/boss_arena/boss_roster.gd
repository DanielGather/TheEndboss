class_name BossRoster
extends Resource
## Die Bosse der Boss-Auswahl in der Reihenfolge der Anzeige. Ein neuer Boss ist ein Eintrag hier,
## ein Eintrag in `GameContent.boss_encounters` und seine Arena-Szene.

@export_group("Bosse")
## Ein Eintrag je Boss.
@export var entries: Array[BossEntry] = []


## Der Eintrag dieses Boss, oder null, wenn es keinen gibt.
func get_entry(boss_id: String) -> BossEntry:
	for entry in entries:
		if entry != null and entry.boss_id == boss_id:
			return entry
	return null


## Prüft sich selbst und die Verweise auf die Inhalte (Regel 8). Leere Liste = gültig: Jeder Boss
## kommt einmal vor, ist in `game_content` bekannt und hat eine Arena, deren Wurzel eine `BossArena`
## mit demselben Boss ist und ein Bild, das zu seinem Sheet passt; jeder Boss der Inhalte steht in
## der Auswahl.
func validate(game_content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var seen_boss_ids: Dictionary[String, bool] = {}
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null:
			problems.append("entries[%d] fehlt." % entry_index)
			continue
		if seen_boss_ids.has(entry.boss_id):
			problems.append('doppelte boss_id "%s".' % entry.boss_id)
		seen_boss_ids[entry.boss_id] = true
		problems.append_array(_find_entry_problems(entry, game_content))

	for encounter in game_content.boss_encounters:
		if encounter != null and not seen_boss_ids.has(encounter.boss_id):
			problems.append('Boss "%s" steht nicht in der Auswahl.' % encounter.boss_id)
	return problems


func _find_entry_problems(entry: BossEntry, game_content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	var prefix := 'Boss "%s"' % entry.boss_id
	if game_content.get_boss_encounter(entry.boss_id) == null:
		problems.append("%s: unbekannt in GameContent.boss_encounters." % prefix)
	if entry.portrait_scale < 1.0:
		problems.append(
			"%s: portrait_scale muss mindestens 1 sein (ist %s)." % [prefix, entry.portrait_scale]
		)
	if entry.portrait == null:
		problems.append("%s: portrait fehlt." % prefix)
	else:
		for portrait_problem: String in entry.portrait.validate(entry.portrait_frame_size):
			problems.append("%s: portrait: %s" % [prefix, portrait_problem])
	if entry.arena_scene == null:
		problems.append("%s: arena_scene fehlt." % prefix)
		return problems

	var arena := entry.arena_scene.instantiate()
	if not arena is BossArena:
		problems.append("%s: arena_scene muss eine BossArena sein." % prefix)
	elif (arena as BossArena).encounter_config.boss_id != entry.boss_id:
		problems.append(
			(
				"%s: die Arena kämpft gegen %s."
				% [prefix, (arena as BossArena).encounter_config.boss_id]
			)
		)
	arena.free()
	return problems
