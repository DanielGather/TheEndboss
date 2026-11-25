class_name AbilityMasteryTreeDef
extends Resource
## Der Talentbaum einer Fähigkeit (PRD Feuerball-Talentbaum 4.2): Ränge, freigeschaltet durch die
## Kills dieser Fähigkeit über den ganzen Account. Generisch: Ein Baum für eine andere Fähigkeit ist
## eine neue .tres mit anderer `ability_id` plus Eintrag in der `MasteryPoolConfig`, kein Code.

@export_group("Fähigkeit")
## Die Fähigkeit des Baums; muss zur Quelle ihrer Treffer passen (`AbilityHit.source_ability_id`).
## Schlüssel des Fortschritts im Spielstand, nie nachträglich ändern. Beispiel: &"fireball".
@export var ability_id: StringName = &""
## Name im Talente-Screen. Beispiel: "Feuerball".
@export var display_name: String = ""

@export_group("Ränge")
## Die Ränge in aufsteigender Kill-Schwelle (mindestens einer).
@export var ranks: Array[MasteryRankDef] = []

@export_group("Optik")
## Bild des Startknotens oben im Baum; leer = ein leerer Ring.
@export var icon_texture: Texture2D
## Wo die Knoten in der Glyphe sitzen (eine Position je Option jedes Rangs).
@export var glyph_layout: MasteryGlyphLayout


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if ability_id.is_empty():
		problems.append("ability_id fehlt.")
	if display_name.is_empty():
		problems.append("display_name fehlt.")
	if ranks.is_empty():
		problems.append("ranks fehlt (mindestens ein Rang).")
	problems.append_array(_find_rank_problems())
	problems.append_array(_find_duplicate_node_problems())
	problems.append_array(_find_requirement_problems())
	problems.append_array(_find_layout_problems())
	return problems


func _find_rank_problems() -> Array[String]:
	var problems: Array[String] = []
	var previous_kills := 0
	for rank_index in ranks.size():
		var rank := ranks[rank_index]
		if rank == null:
			problems.append("ranks[%d] fehlt." % rank_index)
			continue
		for rank_problem in rank.validate():
			problems.append("ranks[%d]: %s" % [rank_index, rank_problem])
		if rank_index > 0 and rank.required_kills <= previous_kills:
			problems.append(
				(
					"ranks[%d]: required_kills muss größer sein als im Rang davor (%d)."
					% [rank_index, previous_kills]
				)
			)
		previous_kills = rank.required_kills
	return problems


func _find_duplicate_node_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary[StringName, bool] = {}
	for rank in ranks:
		if rank == null:
			continue
		for option in rank.options:
			if option == null or option.id.is_empty():
				continue
			if seen_ids.has(option.id):
				problems.append('Knoten-ID "%s" kommt mehrfach vor.' % option.id)
			seen_ids[option.id] = true
	return problems


## Die Voraussetzungen eines Knotens liegen immer im Rang direkt davor.
func _find_requirement_problems() -> Array[String]:
	var problems: Array[String] = []
	var previous_ids: Array[StringName] = []
	for rank in ranks:
		if rank == null:
			continue
		var rank_ids: Array[StringName] = []
		for option in rank.options:
			if option == null:
				continue
			rank_ids.append(option.id)
			for required_id in option.required_node_ids:
				if not previous_ids.has(required_id):
					problems.append(
						(
							'"%s" verlangt "%s", das nicht im Rang davor liegt.'
							% [option.id, required_id]
						)
					)
		previous_ids = rank_ids
	return problems


func _find_layout_problems() -> Array[String]:
	var problems: Array[String] = []
	if glyph_layout == null:
		problems.append("glyph_layout fehlt.")
		return problems
	for layout_problem in glyph_layout.validate():
		problems.append("glyph_layout: %s" % layout_problem)
	if glyph_layout.positions.size() != ranks.size():
		problems.append(
			(
				"glyph_layout: %d Ränge mit Positionen, aber %d Ränge."
				% [glyph_layout.positions.size(), ranks.size()]
			)
		)
		return problems
	for rank_index in ranks.size():
		var rank := ranks[rank_index]
		var position_count := glyph_layout.positions[rank_index].size()
		if rank != null and position_count != rank.options.size():
			problems.append(
				(
					"glyph_layout: Rang %d hat %d Positionen, aber %d Optionen."
					% [rank_index + 1, position_count, rank.options.size()]
				)
			)
	return problems
