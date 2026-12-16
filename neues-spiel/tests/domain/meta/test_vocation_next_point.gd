extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.5, Etappe 4): Die Kopfzeile des Berufungs-Fensters nennt,
# woher der nächste Punkt kommt („Nächster Punkt: Warlock ab 3 Bedingungen“): die niedrigste noch
# nicht geschaffte Stufe über alle Bosse, bei Gleichstand der Boss, der in den Inhalten zuerst steht
# (Warlock, Deathknight, Seelenhirte, Archivar). Keiner, wenn 6
# Punkte verdient oder alle Stufen geschafft sind. Echter Inhalt: je 4 Stufen.
# Nachbesserung 4: Es zählen nur Bosse, die der Spieler betreten darf; sonst der erste gesperrte.

const ALL_BOSSES: PackedStringArray = ["warlock", "deathknight", "soul_shepherd", "archivist"]

var _content: GameContent
var _catalog: VocationCatalog


func before_all() -> void:
	_content = SaveFixture.load_content()
	_catalog = _content.meta_progression.vocations


func _find(
	tiers: Dictionary[String, int], open_boss_ids: PackedStringArray = ALL_BOSSES
) -> VocationNextPoint:
	return VocationNextPoint.find(
		VocationFixture.records(tiers), _content.boss_encounters, _catalog, open_boss_ids
	)


func test_without_any_victory_the_next_point_is_the_first_warlock_tier() -> void:
	var next_point := _find({})

	assert_eq(next_point.boss_id, "warlock")
	assert_eq(next_point.boss_name, "Warlock")
	assert_eq(next_point.tier, 1)
	assert_true(next_point.has_tiers)
	assert_false(next_point.is_locked)


func test_the_lowest_open_tier_wins() -> void:
	# Warlock 3 geschafft (nächste 4), Deathknight 1 (nächste 2), Seelenhirte 0 (nächste 1).
	var next_point := _find({"warlock": 3, "deathknight": 1})

	assert_eq(next_point.boss_id, "soul_shepherd")
	assert_eq(next_point.tier, 1)


func test_on_a_tie_the_boss_listed_first_wins() -> void:
	# Warlock und Deathknight je 1 (nächste 2), Seelenhirte 2, Archivar 1: Gleichstand bei Stufe 2.
	var next_point := _find({"warlock": 1, "deathknight": 1, "soul_shepherd": 2, "archivist": 1})

	assert_eq(next_point.boss_id, "warlock")
	assert_eq(next_point.tier, 2)


func test_the_archivist_gives_up_to_four_points() -> void:
	# 5 Punkte: Warlock 2, Deathknight 2, Seelenhirte 1; offen sind Stufe 3, 3, 2 und der Archivar.
	var next_point := _find({"warlock": 2, "deathknight": 2, "soul_shepherd": 1})

	assert_eq(next_point.boss_id, "archivist")
	assert_eq(next_point.tier, 1)
	assert_true(next_point.has_tiers)
	var catalog := VocationFixture.catalog(99)
	var records := VocationFixture.records(
		{"warlock": 4, "deathknight": 4, "soul_shepherd": 4, "archivist": 3}
	)
	next_point = VocationNextPoint.find(records, _content.boss_encounters, catalog, ALL_BOSSES)
	assert_eq(next_point.boss_id, "archivist")
	assert_eq(next_point.tier, 4)


func test_with_all_allocatable_points_earned_there_is_no_next_point() -> void:
	assert_null(_find({"warlock": 4, "deathknight": 2}), "6 Punkte verdient")
	assert_null(_find({"warlock": 4, "deathknight": 4}), "mehr als 6 verdient")


func test_with_every_tier_cleared_there_is_no_next_point() -> void:
	var catalog := VocationFixture.catalog(99)
	var all_cleared := VocationFixture.records(
		{"warlock": 4, "deathknight": 4, "soul_shepherd": 4, "archivist": 4}
	)

	assert_null(VocationNextPoint.find(all_cleared, _content.boss_encounters, catalog, ALL_BOSSES))


func test_a_locked_boss_is_skipped_while_an_open_one_has_a_tier_left() -> void:
	# Seelenhirte (Stufe 1) wäre die niedrigste, ist aber gesperrt: Warlock und Deathknight je
	# Stufe 3, der Warlock steht zuerst.
	var open_boss_ids := PackedStringArray(["warlock", "deathknight"])
	var next_point := _find({"warlock": 2, "deathknight": 2}, open_boss_ids)

	assert_eq(next_point.boss_id, "warlock")
	assert_eq(next_point.tier, 3)
	assert_false(next_point.is_locked)


func test_without_an_open_tier_the_first_locked_boss_comes_with_its_lock() -> void:
	var catalog := VocationFixture.catalog(99)
	var records := VocationFixture.records({"warlock": 4, "deathknight": 4})

	var next_point := VocationNextPoint.find(
		records, _content.boss_encounters, catalog, PackedStringArray(["warlock", "deathknight"])
	)

	assert_eq(next_point.boss_id, "soul_shepherd")
	assert_eq(next_point.tier, 1)
	assert_true(next_point.is_locked)
