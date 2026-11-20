extends GutTest

# PRD_Sockel_Praegen 6 und 12, Etappe 4: Prägen (1×1 in einen freien Sockel, 1×2 nur bei zwei
# freien, Kosten und XP, das Relikt verschwindet aus dem Lager), Überprägen zerstört das alte,
# Umprägen behält den Wurf und braucht genug Sockel am Ziel, Leeren zerstört.

const RING: String = "ring-1"
const HAT: String = "hat-1"

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


## Meisterwerk-Ring (2 Sockel) und Hut (1 Sockel) im Lager, 50 Kupferbarren, drei Relikte im Lager:
## relic-0 Glutsplitter (Wurf 0,7), relic-1 Seherauge, relic-2 Glutsplitter (Wurf 0,2), relic-3
## Magnetstein.
func _save() -> SaveData:
	var base := SaveFixture.with_materials(
		SaveData.create_new(_content), {"ingot_copper": 50}, _content
	)
	var storage := base.holdings.storage_grid.duplicate()
	storage.append(SaveFixture.entry(RING, "copper_ring", 11, 11))
	storage.append(SaveFixture.entry(HAT, "iron_hat", 0, 9))
	storage.append(SaveFixture.entry("relic-0", "glutsplitter", 11, 0))
	storage.append(SaveFixture.entry("relic-1", "seherauge", 10, 0))
	storage.append(SaveFixture.entry("relic-2", "glutsplitter", 11, 1))
	storage.append(SaveFixture.entry("relic-3", "magnetstein", 11, 2))
	var relics := (
		RelicHoldings
		. create_empty()
		. with_new_relic("relic-0", PackedFloat32Array([0.7]))
		. with_new_relic("relic-1", PackedFloat32Array())
		. with_new_relic("relic-2", PackedFloat32Array([0.2]))
		. with_new_relic("relic-3", PackedFloat32Array([0.5]))
	)
	var qualities: Dictionary[String, int] = {RING: ItemQuality.Tier.MASTERWORK}
	return (
		base
		. with_storage_grid(storage)
		. with_quality_data(qualities, {} as Dictionary[String, String], base.quality_pity)
		. with_meta_progression(base.meta_progression.with_relics(relics))
	)


func _imprint(save_data: SaveData, item_id: String, relic_id: String, index := -1) -> Outcome:
	var plan := RelicImprint.plan_imprint(save_data, item_id, relic_id, index, false, _content)
	if not plan.is_ok:
		return plan
	return RelicImprint.apply(save_data, plan as RelicImprintPlan, _content)


func _after(outcome: Outcome) -> SaveData:
	assert_true(outcome.is_ok, outcome.message)
	return (outcome as RelicImprintResult).save_data


func test_a_small_relic_goes_into_a_free_socket_for_ingots_and_xp() -> void:
	var before := _save()

	var after := _after(_imprint(before, RING, "relic-0"))

	var sockets := after.meta_progression.relics.get_sockets(RING)
	assert_eq(sockets[0].relic_id, "glutsplitter")
	assert_almost_eq(sockets[0].rolls_t[0], 0.7, 0.0001, "der Wurf zieht mit")
	assert_null(after.holdings.find_entry("relic-0"), "das Relikt verschwindet aus dem Lager")
	assert_false(after.meta_progression.relics.relic_rolls.has("relic-0"))
	assert_eq(after.holdings.get_quantities()["ingot_copper"], 45)
	assert_eq(
		(
			after.skills.get_progress(Skills.SkillType.JEWELCRAFTING).xp
			- before.skills.get_progress(Skills.SkillType.JEWELCRAFTING).xp
		),
		15
	)


func test_a_large_relic_needs_two_free_sockets() -> void:
	var before := _save()

	assert_eq(_imprint(before, HAT, "relic-1").code, ErrorCodes.RELIC_IMPRINT_NO_SOCKET)
	var half_full := _after(_imprint(before, RING, "relic-0"))
	assert_eq(_imprint(half_full, RING, "relic-1").code, ErrorCodes.RELIC_IMPRINT_NO_SOCKET)
	var after := _after(_imprint(before, RING, "relic-1"))
	assert_eq(after.holdings.get_quantities()["ingot_copper"], 35, "Legendär kostet 15")


func test_overwriting_destroys_the_old_relic() -> void:
	var with_strong := _after(_imprint(_save(), RING, "relic-0"))
	var full := _after(_imprint(with_strong, RING, "relic-2"))

	var after := _after(_imprint(full, RING, "relic-3", 0))

	assert_eq(_imprint(full, RING, "relic-3", 5).code, ErrorCodes.RELIC_IMPRINT_UNKNOWN_SOCKET)
	assert_eq(
		_imprint(full, RING, "relic-1", 0).code,
		ErrorCodes.RELIC_IMPRINT_NO_SOCKET,
		"ein 1×1 macht nur einen Sockel frei"
	)
	var sockets := after.meta_progression.relics.get_sockets(RING)
	assert_eq([sockets[0].relic_id, sockets[1].relic_id], ["magnetstein", "glutsplitter"])
	assert_almost_eq(sockets[1].rolls_t[0], 0.2, 0.0001, "der schwache bleibt, der starke ist weg")


func test_reminting_keeps_the_roll_and_needs_room_at_the_target() -> void:
	var minted := _after(_imprint(_save(), RING, "relic-0"))

	var plan := RelicImprint.plan_remint(minted, RING, 0, HAT, false, _content)
	var after := _after(RelicImprint.apply(minted, plan as RelicImprintPlan, _content))

	assert_eq(after.meta_progression.relics.get_sockets(RING).size(), 0)
	assert_almost_eq(after.meta_progression.relics.get_sockets(HAT)[0].rolls_t[0], 0.7, 0.0001)
	assert_eq(after.holdings.get_quantities()["ingot_copper"], 35, "Prägen 5, Umprägen 10")
	var large := _after(_imprint(_save(), RING, "relic-1"))
	assert_eq(
		RelicImprint.plan_remint(large, RING, 0, HAT, false, _content).code,
		ErrorCodes.RELIC_IMPRINT_NO_SOCKET
	)


func test_clearing_destroys_the_relic_for_free() -> void:
	var minted := _after(_imprint(_save(), RING, "relic-0"))

	var after := _after(RelicImprint.clear_socket(minted, RING, 0))

	assert_eq(after.meta_progression.relics.get_sockets(RING).size(), 0)
	assert_eq(after.holdings.get_quantities()["ingot_copper"], 45)


func test_without_ingots_nothing_happens_unless_it_is_free() -> void:
	var poor := SaveFixture.with_only_materials(_save(), {} as Dictionary[String, int], _content)

	assert_eq(_imprint(poor, RING, "relic-0").code, ErrorCodes.RELIC_IMPRINT_MISSING_MATERIALS)
	assert_true(RelicImprint.plan_imprint(poor, RING, "relic-0", -1, true, _content).is_ok)
