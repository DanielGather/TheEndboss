class_name VocationFixture
extends RefCounted
## Test-Hilfe der Berufungen (PRD Berufungen und Passivbaum 4.1): ein Katalog mit zwei gleich
## gebauten Berufungen „erste“ und „zweite“. Je Berufung acht Knoten: Stamm stamm_1 → stamm_2, dann
## die Gabel a_1 → a_2 → kern_a und b_1 → b_2 → kern_b (die Kerne sind die Kernregeln). Dazu
## Boss-Rekorde mit geschafften Stufen.


## Ein Katalog mit beiden Berufungen, freigeschaltet vom Deathknight.
static func catalog(max_points: int = 6, change_cost: int = 3) -> VocationCatalog:
	var built := VocationCatalog.new()
	built.unlock_boss_id = "deathknight"
	built.max_allocatable_points = max_points
	built.change_cost_black_ember = change_cost
	built.vocations = [vocation(&"erste"), vocation(&"zweite")] as Array[VocationDef]
	return built


## Eine Berufung mit den acht Knoten (ohne Wirkung).
static func vocation(vocation_id: StringName) -> VocationDef:
	var built := VocationDef.new()
	built.id = vocation_id
	built.display_name = String(vocation_id).capitalize()
	built.description = "Testberufung."
	built.accent_color = Color.RED
	var parents: Dictionary[StringName, StringName] = {
		&"stamm_1": &"",
		&"stamm_2": &"stamm_1",
		&"a_1": &"stamm_2",
		&"a_2": &"a_1",
		&"kern_a": &"a_2",
		&"b_1": &"stamm_2",
		&"b_2": &"b_1",
		&"kern_b": &"b_2",
	}
	var nodes: Array[VocationNodeDef] = []
	for node_id in parents:
		nodes.append(node(node_id, parents[node_id], String(node_id).begins_with("kern")))
	built.nodes = nodes
	return built


static func node(node_id: StringName, parent_id: StringName, is_core: bool) -> VocationNodeDef:
	var built := VocationNodeDef.new()
	built.id = node_id
	built.display_name = String(node_id).capitalize()
	built.description = "Testknoten."
	built.parent_id = parent_id
	built.is_core = is_core
	return built


## Ein neuer Charakter mit genug geschafften Stufen (Deathknight 3, Warlock 3: 6 Punkte), dieser
## Berufung und diesen vergebenen Knoten (echter Inhalt).
static func save_with_vocation(
	content: GameContent, vocation_id: StringName, node_ids: Array[String]
) -> SaveData:
	var save_data := SaveData.create_new(content).with_boss_records(
		records({"deathknight": 3, "warlock": 3})
	)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_vocation(
			VocationState.create(vocation_id, PackedStringArray(node_ids))
		)
	)


## Boss-Rekorde mit diesen geschafften Stufen (boss_id -> höchste geschaffte Stufe, 0 = keine).
static func records(tiers: Dictionary[String, int]) -> Dictionary[String, BossRecord]:
	var built: Dictionary[String, BossRecord] = {}
	for boss_id in tiers:
		var tier := tiers[boss_id]
		built[boss_id] = BossRecord.create(
			maxi(tier, 1), 1 if tier > 0 else 0, BossRecord.NO_BEST_TIME_MS, 0, "", tier
		)
	return built
