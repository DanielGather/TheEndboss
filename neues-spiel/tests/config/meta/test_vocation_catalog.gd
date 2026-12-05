extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.1–4.4, Etappe 2): der Katalog der Berufungen
# (`vocation_catalog.tres`, an der Config der Meta-Progression). Regel 8: alle .tres laden und
# `validate()` aufrufen; dazu die Regeln aus dem PRD (drei Berufungen mit je acht Knoten, zwei
# Kernregeln, 6 Punkte, Wechsel 3 Schwarzglut, frei mit dem Deathknight) und die Prüfungen.

const CONFIG_DIRECTORY: String = "res://src/config"

var _content: GameContent
var _catalog: VocationCatalog


func before_all() -> void:
	_content = SaveFixture.load_content()
	_catalog = _content.meta_progression.vocations


func test_all_vocation_config_files_are_valid() -> void:
	for config_class: Script in [VocationCatalog, VocationDef, VocationNodeDef]:
		var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, config_class)
		for config in all_configs:
			assert_eq(config.call("validate"), [] as Array[String], config.resource_path)
	assert_not_null(_catalog, "Die Meta-Progression kennt den Katalog.")


func test_the_six_vocations_with_their_values() -> void:
	# Seit PRD Zauber2 Etappe 6 (4.8) sechs: Frostweber, Runenmeister, Seelenrufer dazu.
	var ids: Array[StringName] = []
	var emblems: Array[VocationDef.Emblem] = []
	for vocation in _catalog.vocations:
		ids.append(vocation.id)
		assert_false(emblems.has(vocation.emblem), "eigenes Zeichen: %s" % vocation.id)
		emblems.append(vocation.emblem)

	assert_eq(
		ids,
		(
			[
				&"pyromant",
				&"sturmrufer",
				&"blutmagier",
				&"frostweber",
				&"runenmeister",
				&"seelenrufer"
			]
			as Array[StringName]
		)
	)
	assert_eq(_catalog.max_allocatable_points, 6)
	assert_eq(_catalog.change_cost_black_ember, 3)
	assert_eq(_catalog.unlock_boss_id, "deathknight")
	assert_not_null(_content.get_boss_encounter(_catalog.unlock_boss_id))
	assert_not_null(_content.get_item(_content.runes.black_ember.item_id))


func test_every_vocation_has_eight_nodes_and_two_core_rules() -> void:
	for vocation in _catalog.vocations:
		var core_count := 0
		for node_def in vocation.nodes:
			core_count += 1 if node_def.is_core else 0
		assert_eq(vocation.nodes.size(), 8, String(vocation.id))
		assert_eq(core_count, 2, String(vocation.id))


func test_the_accent_colors_differ_clearly() -> void:
	for first in _catalog.vocations.size():
		for second in range(first + 1, _catalog.vocations.size()):
			var first_color := _catalog.vocations[first].accent_color
			var second_color := _catalog.vocations[second].accent_color
			var distance := Vector3(
				first_color.r - second_color.r,
				first_color.g - second_color.g,
				first_color.b - second_color.b
			)
			assert_gt(distance.length(), 0.25, "%d/%d" % [first, second])


func test_six_points_reach_exactly_one_core_rule_in_every_vocation() -> void:
	var records := VocationFixture.records({"deathknight": 4, "warlock": 4, "soul_shepherd": 4})
	for vocation in _catalog.vocations:
		var state := VocationState.create(vocation.id)
		# Breitensuche: jeder Knoten, sobald er vergeben werden kann, bis die Punkte alle sind.
		var progressed := true
		while progressed:
			progressed = false
			for node_def in vocation.nodes:
				var plan := VocationAllocation.plan_allocate(state, _catalog, records, node_def.id)
				if plan.is_ok:
					state = (plan as VocationPlan).vocation_after
					progressed = true
		var cores := 0
		for node_id in state.node_ids:
			cores += 1 if vocation.find_node_def(StringName(node_id)).is_core else 0
		assert_eq(state.node_ids.size(), 6, String(vocation.id))
		assert_lte(cores, 1, String(vocation.id))
		# Jede Kernregel liegt 5 Knoten tief (Stamm 2, Ast 2, Kern): Mit 6 Punkten bleibt einer übrig.
		for node_def in vocation.nodes:
			if node_def.is_core:
				assert_eq(_depth(vocation, node_def), 5, String(node_def.id))


## Wie viele Knoten bis hierher vergeben sein müssen (der Knoten selbst eingeschlossen).
func _depth(vocation: VocationDef, node_def: VocationNodeDef) -> int:
	var depth := 0
	var current := node_def
	while current != null and depth <= vocation.nodes.size():
		depth += 1
		current = vocation.find_node_def(current.parent_id) if current.parent_id != &"" else null
	return depth


func test_validate_reports_a_broken_tree() -> void:
	var vocation := VocationFixture.vocation(&"kaputt")
	vocation.nodes[2].parent_id = &"fehlt"
	vocation.nodes[3].id = &"stamm_1"
	vocation.nodes[1].parent_id = &""
	var leaf := VocationFixture.node(&"hinter_kern", &"kern_b", false)
	vocation.nodes.append(leaf)

	var problems := vocation.validate()

	assert_has(problems, 'nodes: "a_1" hängt an "fehlt", den es nicht gibt.')
	assert_has(problems, 'nodes: Die ID "stamm_1" gibt es doppelt.')
	assert_has(problems, "nodes: Genau ein Knoten braucht keinen Vorgänger (sind 2).")
	assert_has(problems, 'nodes: "hinter_kern" hängt an der Kernregel "kern_b".')


func test_validate_reports_missing_values() -> void:
	var catalog := VocationFixture.catalog(0, -1)
	catalog.unlock_boss_id = ""
	catalog.vocations.append(VocationFixture.vocation(&"erste"))
	var nameless := VocationFixture.node(&"", &"", false)
	nameless.display_name = ""

	var problems := catalog.validate()

	assert_has(problems, "unlock_boss_id fehlt.")
	assert_has(problems, "max_allocatable_points muss größer als 0 sein (ist 0).")
	assert_has(problems, "change_cost_black_ember darf nicht negativ sein (ist -1).")
	assert_has(problems, 'vocations: Die ID "erste" gibt es doppelt.')
	# Seit Etappe 3 ist der Bonus Pflicht.
	assert_eq(
		nameless.validate(),
		(
			[
				"id fehlt.",
				"display_name fehlt.",
				"bonus fehlt (was der Knoten gibt).",
			]
			as Array[String]
		)
	)


func test_the_text_of_a_node_is_the_text_of_its_bonus() -> void:
	# Nachbesserung 4: Der Text steht nur am Bonus, der Knoten liest ihn von dort.
	var node_def := VocationFixture.node(&"stamm_1", &"", false)
	node_def.bonus = PassiveNodeBonus.new()
	node_def.bonus.stats = StatBlock.new()
	node_def.bonus.stats.status_power = 0.1

	assert_has(node_def.validate(), "bonus.description fehlt (der Text des Knotens).")
	node_def.bonus.description = "+10 % Zustandsstärke: stärker."
	assert_eq(node_def.get_description(), "+10 % Zustandsstärke: stärker.")
	assert_eq(node_def.get_summary(), "+10 % Zustandsstärke.")
	assert_false(node_def.validate().has("bonus.description fehlt (der Text des Knotens)."))


func test_every_real_node_has_a_text() -> void:
	var catalog: VocationCatalog = SaveFixture.load_content().meta_progression.vocations
	for vocation in catalog.vocations:
		for node_def in vocation.nodes:
			assert_false(node_def.get_description().strip_edges().is_empty(), String(node_def.id))
