extends SceneTree
## Sucht die stärkste Belegung des Passivbaums für eine Referenzfigur (PRD Stäbe/Runen/Passivbaum
## 9.3, `PassiveBuildSearch`) und druckt sie als Zeile für `balancing_ladder.tres`, dazu die Stärke
## der Figur damit und ihre Aufteilung nach Quelle.
##
##   godot --headless --path . -s res://tools/find_passive_build.gd -- [Figur] [Punkte]
##
##   Figur   Name der Referenzfigur (Standard "Endgear").
##   Punkte  Zahl der Knoten (Standard: so viele, wie die Figur heute hat).
##
## Gemessen wird die Stärke der Leiter (ohne Talente, wie im Boss-Kampf).

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const DEFAULT_FIGURE: String = "Endgear"
const PERCENT: float = 100.0


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var content := load(GAME_CONTENT_PATH) as GameContent
	var figure_name := arguments[0] if arguments.size() > 0 else DEFAULT_FIGURE
	var figure: ReferenceCharacterDef = null
	for candidate in content.balancing.reference_characters:
		if candidate.display_name == figure_name:
			figure = candidate
	if figure == null:
		push_error('Die Referenzfigur "%s" gibt es nicht.' % figure_name)
		quit(1)
		return
	var point_count := int(arguments[1]) if arguments.size() > 1 else figure.passive_nodes.size()
	var tree := PassiveTree.build(content.passive_tree)
	var evaluate := func(node_ids: PackedStringArray) -> float:
		return ReferenceCharacterCalc.measure_with_nodes(figure, content, tree, node_ids)
	var own_score: float = evaluate.call(figure.passive_nodes)
	var build := PassiveBuildSearch.find_best(
		tree, point_count, evaluate, content.balancing.build_search_max_step_cost
	)
	var best_score: float = evaluate.call(build)
	print("Figur: %s, %d Punkte" % [figure.display_name, point_count])
	print("Heutige Liste: Rohwert %.4f" % own_score)
	print(
		(
			"Gefunden:      Rohwert %.4f (%+.1f %%)"
			% [best_score, (best_score / own_score - 1.0) * PERCENT]
		)
	)
	figure.passive_nodes = build
	var breakdown := ReferenceCharacterCalc.compute_breakdown(figure, content)
	print(
		(
			"Stärke %d, Passivbaum %.1f %%, Ausrüstung %.1f %%, Talente %.1f %%, Stab und Runen %.1f %%"
			% [
				roundi(ReferenceCharacterCalc.compute_power(figure, content).power),
				breakdown.get_share(PowerBreakdown.Source.PASSIVE_TREE) * PERCENT,
				breakdown.get_share(PowerBreakdown.Source.GEAR) * PERCENT,
				breakdown.get_share(PowerBreakdown.Source.TALENTS) * PERCENT,
				breakdown.get_share(PowerBreakdown.Source.STAFF_RUNES) * PERCENT,
			]
		)
	)
	var quoted := PackedStringArray()
	for node_id in build:
		quoted.append('"%s"' % node_id)
	print("passive_nodes = PackedStringArray(%s)" % ", ".join(quoted))
	quit()
