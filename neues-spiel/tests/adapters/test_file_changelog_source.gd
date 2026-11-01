extends GutTest

# Neu, ohne TS-Vorlage: `FileChangelogSource` liest den Text der Patchnotes aus einer Datei; fehlt
# sie, ist der Text leer.

var _test_directory: String


func before_each() -> void:
	_test_directory = OS.get_temp_dir().path_join(
		"theendboss_changelog_test_%d_%d" % [Time.get_ticks_usec(), randi()]
	)
	DirAccess.make_dir_recursive_absolute(_test_directory)


func after_each() -> void:
	for file_name in DirAccess.get_files_at(_test_directory):
		DirAccess.remove_absolute(_test_directory.path_join(file_name))
	DirAccess.remove_absolute(_test_directory)


func test_the_text_of_the_file_is_read() -> void:
	var path := _test_directory.path_join("CHANGELOG.md")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("# Patchnotes\n\n## 0.1.0 – 01.11.2026\n- Erste Testversion\n")
	file.close()

	var text := FileChangelogSource.new(path).load_text()

	assert_eq(Changelog.parse(text).get_entries().size(), 1)


func test_a_missing_file_gives_an_empty_text() -> void:
	assert_eq(FileChangelogSource.new(_test_directory.path_join("fehlt.md")).load_text(), "")


func test_the_real_changelog_of_the_project_has_an_entry_for_the_current_version() -> void:
	# Das Release-Skript verlangt es, und der Dialog nach einem Update braucht es.
	var changelog := Changelog.parse(FileChangelogSource.new().load_text())

	assert_not_null(changelog.find_entry(BuildInfoAdapter.get_version()))


func test_the_real_changelog_follows_the_format_and_starts_with_the_first_test_version() -> void:
	var entries := Changelog.parse(FileChangelogSource.new().load_text()).get_entries()

	assert_gt(entries.size(), 1)
	assert_eq(entries[entries.size() - 1].version, "0.1.0")
	assert_eq(entries[entries.size() - 1].lines, ["Erste Testversion"] as Array[String])
	for entry in entries:
		assert_gt(entry.lines.size(), 0, entry.version)
