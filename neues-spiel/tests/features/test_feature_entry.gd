extends GutTest

# Neu, ohne TS-Vorlage (Phase 7a): Ein Eintrag der Navigation kann statt eines Panels eine Szene
# öffnen, die das ganze Fenster füllt (die Boss-Arena, seit 8c auch die Dungeon-Welt; Esc führt
# zurück). Ein Eintrag hat entweder
# ein Panel oder eine Vollbild-Szene, nie beides (Regel 4: Der ungültige Zustand ist nicht
# darstellbar, die Registry lehnt ihn ab). Dazu: Die Wurzel jeder Vollbild-Szene ist ein
# `FullscreenFeature` (das Signal `exit_requested`), damit die Hauptszene sie schließen kann.
# Panels und Seitenspalte: test_feature_registry.gd.

const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"


func _scene_with_root(root_node: Node) -> PackedScene:
	var scene := PackedScene.new()
	scene.pack(root_node)
	root_node.free()
	return scene


func _complete_registry_with(boss_entry: FeatureEntry) -> FeatureRegistry:
	var entries: Array[FeatureEntry] = []
	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		var entry := FeatureEntry.new()
		entry.feature = feature
		entry.label = FeatureFlags.Feature.keys()[feature]
		entry.icon = PlaceholderTexture2D.new()
		entries.append(entry)
	boss_entry.feature = FeatureFlags.Feature.BOSS
	boss_entry.label = "Boss"
	boss_entry.icon = PlaceholderTexture2D.new()
	entries[FeatureFlags.Feature.BOSS] = boss_entry
	var registry := FeatureRegistry.new()
	registry.entries = entries
	return registry


func test_an_entry_has_no_fullscreen_scene_by_default() -> void:
	var entry := FeatureEntry.new()

	assert_null(entry.fullscreen_scene)
	assert_false(entry.opens_fullscreen_scene())


func test_an_entry_with_a_fullscreen_scene_opens_it_and_counts_as_built() -> void:
	var entry := FeatureEntry.new()
	entry.fullscreen_scene = PackedScene.new()

	assert_true(entry.opens_fullscreen_scene())
	assert_true(entry.is_built())


func test_an_entry_with_only_a_panel_does_not_open_a_fullscreen_scene() -> void:
	var entry := FeatureEntry.new()
	entry.panel_scene = PackedScene.new()

	assert_false(entry.opens_fullscreen_scene())
	assert_true(entry.is_built())


func test_the_real_registry_opens_only_passive_tree_and_vocations_from_the_navigation() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	assert_not_null(registry, "%s lässt sich nicht als FeatureRegistry laden" % REGISTRY_PATH)
	if registry == null:
		return

	# Seit 15.11.2026 füllt der Passivbaum das Fenster direkt aus der Navigation, seit 04.12.2026
	# auch die Berufung (PRD Berufungen Etappe 4).
	var fullscreen_features: Array[FeatureFlags.Feature] = [
		FeatureFlags.Feature.PASSIVE_TREE, FeatureFlags.Feature.VOCATIONS
	]
	for entry in registry.entries:
		assert_eq(entry.opens_fullscreen_scene(), entry.feature in fullscreen_features, entry.label)
	# Boss und Dungeon zeigen ihre Auswahl; sie bittet selbst um die Arena bzw. die Welt.
	var boss_panel := registry.get_entry(FeatureFlags.Feature.BOSS).panel_scene
	assert_eq(boss_panel.resource_path, "res://src/features/boss_arena/boss_select_panel.tscn")
	var dungeon_panel := registry.get_entry(FeatureFlags.Feature.DUNGEON).panel_scene
	assert_eq(dungeon_panel.resource_path, "res://src/features/dungeon/panel/dungeon_panel.tscn")


func test_an_entry_with_a_panel_and_a_fullscreen_scene_is_rejected() -> void:
	var boss_entry := FeatureEntry.new()
	boss_entry.panel_scene = PackedScene.new()
	boss_entry.fullscreen_scene = _scene_with_root(FullscreenFeature.new())

	var problems := " ".join(_complete_registry_with(boss_entry).validate())

	assert_string_contains(problems, "panel_scene")
	assert_string_contains(problems, "fullscreen_scene")


func test_a_fullscreen_scene_whose_root_is_no_fullscreen_feature_is_rejected() -> void:
	var boss_entry := FeatureEntry.new()
	boss_entry.fullscreen_scene = _scene_with_root(Node2D.new())

	var problems := " ".join(_complete_registry_with(boss_entry).validate())

	assert_string_contains(problems, "FullscreenFeature")


func test_a_fullscreen_scene_with_the_right_root_is_valid() -> void:
	var boss_entry := FeatureEntry.new()
	boss_entry.fullscreen_scene = _scene_with_root(FullscreenFeature.new())

	assert_eq(_complete_registry_with(boss_entry).validate(), [] as Array[String])


func test_a_fullscreen_feature_announces_that_it_wants_to_close() -> void:
	var fullscreen_feature := autofree(FullscreenFeature.new()) as FullscreenFeature
	watch_signals(fullscreen_feature)

	fullscreen_feature.exit_requested.emit()

	assert_signal_emitted(fullscreen_feature, "exit_requested")
