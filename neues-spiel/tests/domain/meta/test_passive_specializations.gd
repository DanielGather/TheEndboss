extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4, Etappe 7): Meisterschaften. Jeder Cluster gehört zu einem
# Thema; mit einem großen Knoten des Themas lässt sich eine von drei Meisterschaften wählen
# (kostenlos, jederzeit neu). Ohne großen Knoten ruht die Wahl: Sie bleibt gespeichert, wirkt aber
# nicht. Fehlercodes für unbekanntes Thema, unbekannte Meisterschaft, gesperrtes Thema und schon
# gewählte Meisterschaft.

var _config: PassiveTreeConfig
var _tree: PassiveTree


func before_all() -> void:
	_config = SpecializationFixture.load_config()
	_tree = PassiveTree.build(_config)


func _with_notable(cluster_id: String) -> PackedStringArray:
	return SpecializationFixture.path_to(_tree, ["%s:notable" % cluster_id] as Array[String])


func _choose(allocated: PackedStringArray, theme_id: StringName, option_id: StringName) -> Outcome:
	return PassiveSpecializations.plan_choose(
		_config, allocated, {} as Dictionary[String, String], theme_id, option_id
	)


func test_without_a_notable_no_theme_is_open() -> void:
	assert_eq(PassiveSpecializations.get_open_theme_ids(_config, PackedStringArray()), [])


func test_a_notable_opens_exactly_its_theme() -> void:
	var allocated := _with_notable("glut")

	assert_true(PassiveSpecializations.is_theme_open(_config, allocated, &"angriff"))
	assert_false(PassiveSpecializations.is_theme_open(_config, allocated, &"leben"))


func test_small_nodes_of_a_cluster_do_not_open_its_theme() -> void:
	var allocated := SpecializationFixture.path_to(_tree, ["glut:small:0"] as Array[String])

	assert_false(allocated.has("glut:notable"))
	assert_false(PassiveSpecializations.is_theme_open(_config, allocated, &"angriff"))


func test_choosing_with_a_notable_of_the_theme_works() -> void:
	var outcome := _choose(_with_notable("glut"), &"angriff", &"wuchtwurf")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(
		(outcome as PassiveSpecializationPlan).choices_after,
		{"angriff": "wuchtwurf"} as Dictionary[String, String]
	)


func test_choosing_without_a_notable_of_the_theme_is_locked() -> void:
	var outcome := _choose(_with_notable("glut"), &"leben", &"letzte_bastion")

	assert_eq(outcome.code, ErrorCodes.PASSIVE_SPECIALIZATION_LOCKED)


func test_unknown_theme_and_option_are_rejected() -> void:
	var allocated := _with_notable("glut")

	assert_eq(
		_choose(allocated, &"gibt_es_nicht", &"wuchtwurf").code,
		ErrorCodes.PASSIVE_SPECIALIZATION_UNKNOWN_THEME
	)
	assert_eq(
		_choose(allocated, &"angriff", &"letzte_bastion").code,
		ErrorCodes.PASSIVE_SPECIALIZATION_UNKNOWN_OPTION,
		"eine Meisterschaft eines anderen Themas"
	)


func test_the_same_choice_twice_is_rejected_but_another_replaces_it() -> void:
	var allocated := _with_notable("glut")
	var chosen: Dictionary[String, String] = {"angriff": "wuchtwurf"}

	var same := PassiveSpecializations.plan_choose(
		_config, allocated, chosen, &"angriff", &"wuchtwurf"
	)
	var other := PassiveSpecializations.plan_choose(
		_config, allocated, chosen, &"angriff", &"unversehrt"
	)

	assert_eq(same.code, ErrorCodes.PASSIVE_SPECIALIZATION_ALREADY_CHOSEN)
	assert_eq((other as PassiveSpecializationPlan).choices_after["angriff"], "unversehrt")


func test_a_choice_rests_without_a_notable_and_works_again_with_one() -> void:
	var chosen: Dictionary[String, String] = {"angriff": "wuchtwurf"}

	var resting := PassiveSpecializations.collect_bonuses(_config, PackedStringArray(), chosen)
	var working := PassiveSpecializations.collect_bonuses(_config, _with_notable("wucht"), chosen)

	assert_eq(resting.size(), 0, "ruht")
	assert_eq(working.size(), 1, "jeder große Knoten des Themas öffnet es")
	assert_eq(
		PassiveSpecializations.get_chosen_option(_config, chosen, &"angriff").id,
		&"wuchtwurf",
		"die Wahl bleibt gespeichert"
	)


func test_an_unknown_stored_choice_counts_as_none() -> void:
	var chosen: Dictionary[String, String] = {"angriff": "alt", "weg": "auch_alt"}

	assert_eq(PassiveSpecializations.collect_bonuses(_config, _with_notable("glut"), chosen), [])
