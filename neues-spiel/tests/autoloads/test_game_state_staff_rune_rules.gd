extends GameStateTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): Der Runenmeister wirkt am Stab im Kampf
# (`get_staff_loadout`), nicht in der gemessenen Stärke (`get_staff_loadout(false)`, PRD
# Berufungen und Passivbaum 5.7). Wird der Fünfte Platz zurückgenommen, kommt die Rune darin ins
# Lager zurück.

const TOLERANCE: float = 0.0001
const RUNE_A: Array[String] = [
	"schmelztiegel", "runenchor", "leichte_last", "fairer_handel", "fuenfter_platz"
]


func _with_rune_in_every_slot(save_data: SaveData, slot_count: int) -> SaveData:
	var staff := StaffRules.find_active_staff_entry(save_data.holdings, game_content)
	var rune_set := save_data.meta_progression.staff_runes.get_set(staff.instance_id)
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in slot_count:
		supports[slot_index] = SocketedRune.create(&"heavy_ember", 1)
	var skill := rune_set.skill_rune_id if rune_set != null else &"fireball"
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(
			StaffRunes.create({staff.instance_id: StaffRuneSet.create(skill, supports)})
		)
	)


func test_the_fifth_slot_counts_in_the_fight_but_not_in_the_measured_power() -> void:
	start_with(SaveFixture.with_staff(SaveData.create_new(game_content), game_content))
	var plain := game_state.get_staff_loadout() as StaffLoadout
	assert_not_null(plain, "Testvoraussetzung: der Startstab")
	var without := game_state._measure_power(game_state.get_allocated_passive_nodes()).power

	start_with(
		SaveFixture.with_staff(
			VocationFixture.save_with_vocation(game_content, &"runenmeister", RUNE_A), game_content
		)
	)

	var fight := game_state.get_staff_loadout() as StaffLoadout
	var measured := game_state.get_staff_loadout(false) as StaffLoadout
	assert_eq(fight.support_slot_count, plain.support_slot_count + 1)
	assert_eq(measured.support_slot_count, plain.support_slot_count)
	assert_almost_eq(
		game_state._measure_power(game_state.get_allocated_passive_nodes()).power,
		without,
		TOLERANCE
	)
	assert_true(game_state.get_staff_rune_rules().free_merge)


func test_refunding_the_fifth_slot_returns_its_rune_to_the_storage() -> void:
	var save_data := SaveFixture.with_staff(
		VocationFixture.save_with_vocation(game_content, &"runenmeister", RUNE_A), game_content
	)
	start_with(save_data)
	var slot_count := (game_state.get_staff_loadout() as StaffLoadout).support_slot_count
	start_with(_with_rune_in_every_slot(save_data, slot_count))
	var before := game_state.save_data.holdings.count_of("rune_heavy_ember_1")

	var outcome := game_state.refund_vocation_node(&"fuenfter_platz")

	assert_true(outcome.is_ok, outcome.message)
	var loadout := game_state.get_staff_loadout() as StaffLoadout
	assert_eq(loadout.support_slot_count, slot_count - 1)
	assert_eq(game_state.save_data.holdings.count_of("rune_heavy_ember_1"), before + 1)
