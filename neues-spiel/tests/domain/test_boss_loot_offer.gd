extends GutTest

# Neu, ohne TS-Vorlage (Phase 7d): `useBossLootOffer.ts` in TheIdle hält die Auswahl nach einem
# Boss-Sieg als React-State: die angebotenen Item-IDs und `BossLootClaimStatus` (choosing, claiming,
# failed mit Meldung, claimed mit Item). Hier ist das ein Zustand der Domain (Regel 5), den die
# Szene `BossLootChoice` zeigt: `roll` zieht das Angebot (`roll_boss_loot_offer`, Würfel als
# Parameter), `begin_claim` sperrt die Auswahl, solange abgeholt wird, `finish_claim` übernimmt das
# Ergebnis von `GameState.claim_boss_loot`. Bei einem Fehlschlag (z. B. volles Lager,
# BOSS_LOOT_NO_STORAGE_SPACE) bleibt die Auswahl offen: `failed` lässt wieder wählen.
#
# Erwartungen von Hand: Die Beutetabelle des Warlock bietet 2 von 10 Items an (Dropchancen aus
# `warlock.loot.ts`).

const OFFERED: Array[String] = ["warlock_helm", "warlock_ring"]


func _offer() -> BossLootOffer:
	return BossLootOffer.create(OFFERED)


func _failure_outcome() -> Outcome:
	return Outcome.failure(
		ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE, "Im Lager ist kein Platz mehr für dieses Item."
	)


# Anlegen


func test_a_new_offer_is_choosing_and_keeps_the_offered_items_in_order() -> void:
	var offer := _offer()

	assert_eq(offer.get_phase(), BossLootOffer.Phase.CHOOSING)
	assert_eq(offer.offered_item_ids, OFFERED)
	assert_true(offer.is_choosable())


func test_the_offer_does_not_share_its_list_with_the_caller() -> void:
	var offered_ids: Array[String] = ["warlock_helm", "warlock_ring"]
	var offer := BossLootOffer.create(offered_ids)

	offered_ids.append("warlock_boots")

	assert_eq(offer.offered_item_ids, OFFERED)


func test_a_new_offer_has_no_claim_and_no_failure() -> void:
	var offer := _offer()

	assert_eq(offer.get_claimed_item_id(), "")
	assert_null(offer.get_failure())


# Auswählen und Abholen


func test_choosing_an_offered_item_starts_the_claim() -> void:
	var offer := _offer()

	var accepted := offer.begin_claim("warlock_ring")

	assert_true(accepted)
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CLAIMING)
	assert_eq(offer.get_claiming_item_id(), "warlock_ring")
	assert_false(offer.is_choosable(), "solange abgeholt wird, sind die Knöpfe gesperrt")


func test_an_item_that_was_not_offered_cannot_be_chosen() -> void:
	var offer := _offer()

	var accepted := offer.begin_claim("warlock_boots")

	assert_false(accepted)
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CHOOSING)


func test_a_second_choice_while_claiming_is_ignored() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")

	var accepted := offer.begin_claim("warlock_helm")

	assert_false(accepted)
	assert_eq(offer.get_claiming_item_id(), "warlock_ring")


func test_a_successful_claim_is_claimed_with_the_chosen_item() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")

	var finished := offer.finish_claim(Outcome.success())

	assert_true(finished)
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CLAIMED)
	assert_eq(offer.get_claimed_item_id(), "warlock_ring")
	assert_false(offer.is_choosable())
	assert_null(offer.get_failure())


func test_a_failed_claim_keeps_the_choice_open_with_the_message_of_the_domain() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")

	offer.finish_claim(_failure_outcome())

	assert_eq(offer.get_phase(), BossLootOffer.Phase.FAILED)
	assert_true(offer.is_choosable(), "z. B. volles Lager: wählen bleibt möglich")
	assert_eq(offer.get_failure().code, ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE)
	assert_eq(offer.get_failure().message, "Im Lager ist kein Platz mehr für dieses Item.")
	assert_eq(offer.get_claimed_item_id(), "", "nichts wurde abgeholt")


func test_after_a_failure_another_item_can_be_chosen_and_claimed() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")
	offer.finish_claim(_failure_outcome())

	var accepted := offer.begin_claim("warlock_helm")
	offer.finish_claim(Outcome.success())

	assert_true(accepted)
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CLAIMED)
	assert_eq(offer.get_claimed_item_id(), "warlock_helm")
	assert_null(offer.get_failure(), "der alte Fehler ist weg")


func test_after_a_failure_the_same_item_can_be_tried_again() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")
	offer.finish_claim(_failure_outcome())

	var accepted := offer.begin_claim("warlock_ring")

	assert_true(accepted)
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CLAIMING)
	assert_null(offer.get_failure(), "während des neuen Versuchs gilt der alte Fehler nicht mehr")


func test_nothing_is_being_claimed_before_and_after_the_claim() -> void:
	var offer := _offer()
	assert_eq(offer.get_claiming_item_id(), "", "vorher")

	offer.begin_claim("warlock_ring")
	offer.finish_claim(_failure_outcome())
	assert_eq(offer.get_claiming_item_id(), "", "nach einem Fehlschlag")

	offer.begin_claim("warlock_ring")
	offer.finish_claim(Outcome.success())
	assert_eq(offer.get_claiming_item_id(), "", "nach dem Erfolg")


func test_a_claimed_offer_cannot_be_chosen_again() -> void:
	var offer := _offer()
	offer.begin_claim("warlock_ring")
	offer.finish_claim(Outcome.success())

	var accepted := offer.begin_claim("warlock_helm")

	assert_false(accepted)
	assert_eq(offer.get_claimed_item_id(), "warlock_ring")


func test_a_result_without_a_claim_in_progress_is_ignored() -> void:
	var choosing := _offer()
	var claimed := _offer()
	claimed.begin_claim("warlock_ring")
	claimed.finish_claim(Outcome.success())

	assert_false(choosing.finish_claim(Outcome.success()))
	assert_false(claimed.finish_claim(_failure_outcome()))
	assert_eq(choosing.get_phase(), BossLootOffer.Phase.CHOOSING)
	assert_eq(claimed.get_phase(), BossLootOffer.Phase.CLAIMED)


# Würfeln


func test_rolling_offers_the_items_roll_boss_loot_offer_picks() -> void:
	var content := SaveFixture.load_content()
	var loot_table := content.get_boss_loot_table("warlock")

	var offer := BossLootOffer.roll(loot_table, BossLootFixture.seeded_rng(7))

	var expected := BossLoot.roll_boss_loot_offer(loot_table, BossLootFixture.seeded_rng(7))
	assert_eq(offer.offered_item_ids, expected)
	assert_eq(offer.offered_item_ids.size(), 2, "offered_item_count des Warlock")
	assert_eq(offer.get_phase(), BossLootOffer.Phase.CHOOSING)


func test_rolling_never_offers_the_same_item_twice_and_only_items_of_the_table() -> void:
	var loot_table := SaveFixture.load_content().get_boss_loot_table("warlock")

	for seed_value in 40:
		var offer := BossLootOffer.roll(loot_table, BossLootFixture.seeded_rng(seed_value))

		assert_eq(offer.offered_item_ids.size(), 2, "Seed %d" % seed_value)
		assert_ne(offer.offered_item_ids[0], offer.offered_item_ids[1], "Seed %d" % seed_value)
		for offered_item_id in offer.offered_item_ids:
			assert_true(
				loot_table.has_drop(offered_item_id),
				"%s im Seed %d" % [offered_item_id, seed_value]
			)


func test_a_table_with_nothing_that_can_drop_gives_no_offer() -> void:
	var drops: Array[BossLootDrop] = [BossLootFixture.drop("warlock_helm", 0.0)]
	var loot_table := BossLootFixture.table(drops, 1)

	var offer := BossLootOffer.roll(loot_table, BossLootFixture.seeded_rng(1))

	assert_null(offer)
