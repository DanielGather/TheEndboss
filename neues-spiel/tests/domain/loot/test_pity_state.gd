extends GutTest

# PRD_Beute_Fortschrittskette 5 und 16 ("PityState"): Nach `guarantee_after` Versuchen ohne Treffer
# ist der nächste Versuch garantiert; ein Treffer setzt zurück; im Spielstand bleiben nur die
# Zähler der Regeln mit `persistent`.

const IRON_KEY: String = "crypt_iron_elite"
const GOLD_KEY: String = "chest_gold"
const RUN_KEY: String = "run_only"

var _rules: PityRulesConfig


func before_each() -> void:
	_rules = (
		LootFixture
		. rules(
			[
				LootFixture.rule(IRON_KEY, 3),
				LootFixture.rule(GOLD_KEY, 25),
				LootFixture.rule(RUN_KEY, 2, false),
			]
		)
	)


func test_a_new_state_has_no_misses_and_nothing_is_due() -> void:
	var pity := PityState.create(_rules)

	assert_eq(pity.get_misses(IRON_KEY), 0)
	assert_false(pity.is_due(IRON_KEY))


func test_a_miss_counts_up_and_a_hit_resets() -> void:
	var pity := PityState.create(_rules)

	pity.record_attempt(IRON_KEY, false)
	pity.record_attempt(IRON_KEY, false)
	assert_eq(pity.get_misses(IRON_KEY), 2)
	pity.record_attempt(IRON_KEY, true)

	assert_eq(pity.get_misses(IRON_KEY), 0)


func test_the_guarantee_is_due_exactly_after_guarantee_after_misses() -> void:
	var pity := PityState.create(_rules)
	for miss in 2:
		pity.record_attempt(IRON_KEY, false)
	assert_false(pity.is_due(IRON_KEY), "nach 2 von 3 Fehlversuchen")

	pity.record_attempt(IRON_KEY, false)

	assert_true(pity.is_due(IRON_KEY), "nach 3 Fehlversuchen ist der 4. Versuch garantiert")


func test_the_state_starts_from_the_saved_misses() -> void:
	var saved: Dictionary[String, int] = {GOLD_KEY: 24}

	var pity := PityState.create(_rules, saved)
	pity.record_attempt(GOLD_KEY, false)

	assert_true(pity.is_due(GOLD_KEY))
	assert_eq(saved[GOLD_KEY], 24, "der Spielstand bleibt unverändert")


func test_only_counters_of_persistent_rules_are_saved() -> void:
	var pity := PityState.create(_rules)
	pity.record_attempt(IRON_KEY, false)
	pity.record_attempt(RUN_KEY, false)

	var saved := pity.get_persistent_misses()

	assert_eq(saved, {IRON_KEY: 1} as Dictionary[String, int])


func test_saved_misses_of_a_key_without_rule_are_dropped() -> void:
	# Eine Regel, die es nicht mehr gibt, macht den Spielstand nicht unlesbar; ihr Zähler verfällt.
	var saved: Dictionary[String, int] = {"removed_rule": 5, IRON_KEY: 1}

	var pity := PityState.create(_rules, saved)

	assert_eq(pity.get_persistent_misses(), {IRON_KEY: 1} as Dictionary[String, int])


func test_an_unknown_key_is_logged_and_never_due() -> void:
	var pity := PityState.create(_rules)

	pity.record_attempt("unknown", false)
	assert_push_error(ErrorCodes.LOOT_UNKNOWN_PITY_KEY)
	assert_false(pity.is_due("unknown"))
	assert_push_error(ErrorCodes.LOOT_UNKNOWN_PITY_KEY)

	assert_eq(pity.get_misses("unknown"), 0)
