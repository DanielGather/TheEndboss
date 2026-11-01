extends GutTest

# Neu, ohne TS-Vorlage: die Entscheidung, ob nach dem Start Patchnotes erscheinen (PRD A4).
# Fälle: erster Start, gleiche Version, Update über mehrere Versionen, Downgrade, fehlender Eintrag.

const TEXT: String = """# Patchnotes

## 0.1.3 – 4
- d

## 0.1.2 – 3
- c

## 0.1.1 – 2
- b

## 0.1.0 – 1
- a
"""


func _plan(last_seen_version: String, current_version: String) -> PatchNotesPlan:
	return PatchNotesPlan.plan_patch_notes(
		Changelog.parse(TEXT), last_seen_version, current_version
	)


func _versions_of(plan: PatchNotesPlan) -> Array[String]:
	var versions: Array[String] = []
	for entry in plan.entries:
		versions.append(entry.version)
	return versions


func test_the_first_start_shows_nothing_and_remembers_the_current_version() -> void:
	var plan := _plan("", "0.1.1")

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "0.1.1")


func test_a_broken_remembered_version_counts_as_a_first_start() -> void:
	var plan := _plan("kaputt", "0.1.1")

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "0.1.1")


func test_the_same_version_does_nothing() -> void:
	var plan := _plan("0.1.1", "0.1.1")

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "")


func test_an_update_shows_the_entry_of_the_new_version_and_remembers_after_ok() -> void:
	var plan := _plan("0.1.0", "0.1.1")

	assert_true(plan.should_show)
	assert_eq(_versions_of(plan), ["0.1.1"] as Array[String])
	assert_eq(plan.version_to_remember, "0.1.1")


func test_an_update_over_several_versions_shows_all_in_between_newest_first() -> void:
	var plan := _plan("0.1.0", "0.1.3")

	assert_true(plan.should_show)
	assert_eq(_versions_of(plan), ["0.1.3", "0.1.2", "0.1.1"] as Array[String])


func test_entries_newer_than_the_current_version_are_not_shown() -> void:
	var plan := _plan("0.1.0", "0.1.2")

	assert_eq(_versions_of(plan), ["0.1.2", "0.1.1"] as Array[String])


func test_a_downgrade_shows_nothing_and_keeps_the_remembered_version() -> void:
	var plan := _plan("0.1.3", "0.1.1")

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "")


func test_without_an_entry_in_between_there_is_no_dialog_but_the_version_is_remembered() -> void:
	var plan := _plan("0.1.3", "0.1.4")

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "0.1.4")


func test_an_unknown_current_version_does_nothing() -> void:
	var plan := _plan("0.1.0", BuildInfoAdapter.UNKNOWN_VERSION)

	assert_false(plan.should_show)
	assert_eq(plan.version_to_remember, "")


func test_versions_compare_semantically() -> void:
	var text := "## 0.1.10 – 1\n- zehn\n\n## 0.1.9 – 2\n- neun\n"

	var plan := PatchNotesPlan.plan_patch_notes(Changelog.parse(text), "0.1.9", "0.1.10")

	assert_true(plan.should_show)
	assert_eq(plan.entries[0].version, "0.1.10")
