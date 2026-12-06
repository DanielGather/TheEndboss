extends GutTest

# Portiert aus featureRegistry.ts (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): die
# Navigation der Hauptszene hat einen Eintrag je Feature (Beschriftung und Panel); die
# eingeschalteten Features (`FeatureFlags`) erscheinen in der Reihenfolge des Enums. Holzfäller,
# Bergbau und Sägewerk entfallen (Beschluss 19). Belegt sind Schmelze, Juwelier, Charakter und
# Profil (6a) mit einem Panel, der Boss (7a) und der Dungeon (8c) mit einer Vollbild-Szene (Arena
# und Dungeon-Welt mit Start-Bildschirm, siehe test_feature_entry.gd). Die Schmiede hat seit dem
# Abbau des Schmiedens von Ausrüstung (06.12.2026) keinen Eintrag mehr; der Enum-Wert bleibt.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft, plus die Werte
# (Beschriftungen wie in `FEATURE_REGISTRY` der Referenz).

const REGISTRY_DIRECTORY: String = "res://src/features"
const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _entry(
	feature: FeatureFlags.Feature, label: String, panel_scene: PackedScene = null
) -> FeatureEntry:
	var entry := FeatureEntry.new()
	entry.feature = feature
	entry.label = label
	entry.panel_scene = panel_scene
	entry.icon = PlaceholderTexture2D.new()
	return entry


## Eine Registry mit einem Eintrag je Feature (Beschriftung = Name des Enum-Werts).
func _complete_registry() -> FeatureRegistry:
	var entries: Array[FeatureEntry] = []
	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		entries.append(_entry(feature, FeatureFlags.Feature.keys()[feature]))
	var registry := FeatureRegistry.new()
	registry.entries = entries
	return registry


func test_all_feature_registry_files_are_valid() -> void:
	var all_registries := ResourceScan.load_all_of_class(REGISTRY_DIRECTORY, FeatureRegistry)

	assert_gt(all_registries.size(), 0, "Keine FeatureRegistry-.tres unter %s" % REGISTRY_DIRECTORY)
	for registry in all_registries:
		var problems := (registry as FeatureRegistry).validate()
		assert_eq(problems, [] as Array[String], registry.resource_path)


func test_the_real_registry_has_the_labels_of_the_reference_project() -> void:
	# FEATURE_REGISTRY in featureRegistry.ts: Schmelze, Juwelier (neu), Boss, Dungeon, Charakter,
	# Profil (die Schmiede der Referenz entfällt).
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	assert_not_null(registry, "%s lässt sich nicht als FeatureRegistry laden" % REGISTRY_PATH)
	if registry == null:
		return

	var expected_labels: Dictionary[FeatureFlags.Feature, String] = {
		FeatureFlags.Feature.SMELTING: "Schmelze",
		FeatureFlags.Feature.JEWELCRAFTING: "Juwelier",
		FeatureFlags.Feature.BOSS: "Boss",
		FeatureFlags.Feature.DUNGEON: "Dungeon",
		FeatureFlags.Feature.CHARACTER: "Charakter",
		FeatureFlags.Feature.PROFILE: "Profil",
		FeatureFlags.Feature.TALENTS: "Talente",
		FeatureFlags.Feature.PASSIVE_TREE: "Passivbaum",
		FeatureFlags.Feature.SHOP: "Shop",
		FeatureFlags.Feature.ENCYCLOPEDIA: "Enzyklopädie",
		FeatureFlags.Feature.VOCATIONS: "Berufung",
	}
	for feature in expected_labels:
		assert_eq(registry.get_entry(feature).label, expected_labels[feature])


func test_the_built_features_have_a_scene_and_the_others_do_not() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	var built_features: Array[FeatureFlags.Feature] = [
		FeatureFlags.Feature.SMELTING,
		FeatureFlags.Feature.JEWELCRAFTING,
		FeatureFlags.Feature.BOSS,
		FeatureFlags.Feature.DUNGEON,
		FeatureFlags.Feature.CHARACTER,
		FeatureFlags.Feature.PROFILE,
		FeatureFlags.Feature.TALENTS,
		FeatureFlags.Feature.PASSIVE_TREE,
		FeatureFlags.Feature.SHOP,
		FeatureFlags.Feature.ENCYCLOPEDIA,
		FeatureFlags.Feature.VOCATIONS,
	]

	for entry in registry.entries:
		assert_eq(entry.is_built(), built_features.has(entry.feature), entry.label)


func test_the_dungeon_shows_its_selection_as_a_panel() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	var dungeon := registry.get_entry(FeatureFlags.Feature.DUNGEON)

	assert_false(dungeon.opens_fullscreen_scene())
	assert_eq(
		dungeon.panel_scene.resource_path, "res://src/features/dungeon/panel/dungeon_panel.tscn"
	)
	assert_null(dungeon.fullscreen_scene)


func test_every_entry_has_a_lucide_symbol() -> void:
	# PRD UI-Überarbeitung, Etappe 4: Die Seitenleiste zeigt je Eintrag ein Symbol.
	var registry := load(REGISTRY_PATH) as FeatureRegistry

	for entry in registry.entries:
		assert_not_null(entry.icon, entry.label)
		if entry.icon != null:
			assert_string_starts_with(entry.icon.resource_path, "res://assets/icons/lucide/")


func test_the_entries_are_sorted_into_the_groups_of_the_sidebar() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	var expected_groups: Dictionary[FeatureFlags.Feature, FeatureEntry.NavGroup] = {
		FeatureFlags.Feature.BOSS: FeatureEntry.NavGroup.COMBAT,
		FeatureFlags.Feature.DUNGEON: FeatureEntry.NavGroup.COMBAT,
		FeatureFlags.Feature.CHARACTER: FeatureEntry.NavGroup.CHARACTER,
		FeatureFlags.Feature.TALENTS: FeatureEntry.NavGroup.CHARACTER,
		FeatureFlags.Feature.PASSIVE_TREE: FeatureEntry.NavGroup.CHARACTER,
		FeatureFlags.Feature.SMELTING: FeatureEntry.NavGroup.CRAFTING,
		FeatureFlags.Feature.JEWELCRAFTING: FeatureEntry.NavGroup.CRAFTING,
		FeatureFlags.Feature.SHOP: FeatureEntry.NavGroup.TRADE,
		FeatureFlags.Feature.PROFILE: FeatureEntry.NavGroup.ACCOUNT,
		FeatureFlags.Feature.ENCYCLOPEDIA: FeatureEntry.NavGroup.KNOWLEDGE,
	}

	for feature in expected_groups:
		assert_eq(
			registry.get_entry(feature).nav_group,
			expected_groups[feature],
			FeatureFlags.Feature.keys()[feature]
		)


func test_an_entry_without_symbol_is_rejected() -> void:
	var registry := (load(REGISTRY_PATH) as FeatureRegistry).duplicate(true) as FeatureRegistry
	registry.entries[0].icon = null

	assert_string_contains(" ".join(registry.validate()), "icon")


func test_the_real_registry_covers_every_feature_of_the_flags_but_smithing() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry

	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		if feature == FeatureFlags.Feature.SMITHING:
			assert_null(registry.get_entry(feature), "die Schmiede hat keinen Eintrag mehr")
			continue
		assert_not_null(registry.get_entry(feature), FeatureFlags.Feature.keys()[feature])


func test_the_enabled_entries_follow_the_flags_in_the_order_of_the_enum() -> void:
	var registry := _complete_registry()
	var flags := FeatureFlags.new()
	flags.stations_in_inventory = false
	flags.smithing = false
	flags.dungeon = false

	var labels: Array[String] = []
	for entry in registry.get_enabled_entries(flags):
		labels.append(entry.label)

	assert_eq(
		labels,
		(
			[
				"SMELTING",
				"JEWELCRAFTING",
				"BOSS",
				"CHARACTER",
				"PROFILE",
				"TALENTS",
				"PASSIVE_TREE",
				"SHOP",
				"ENCYCLOPEDIA",
				"VOCATIONS",
			]
			as Array[String]
		)
	)


func test_an_enabled_feature_without_an_entry_is_left_out() -> void:
	# `validate()` meldet so eine Registry; die Navigation darf trotzdem keinen leeren Eintrag haben.
	var registry := _complete_registry()
	registry.entries.remove_at(1)

	var flags := FeatureFlags.new()
	flags.stations_in_inventory = false

	var entries := registry.get_enabled_entries(flags)

	assert_eq(entries.size(), 11)
	for entry in entries:
		assert_not_null(entry)


func test_the_real_flags_enable_all_twelve_features_and_nine_navigation_entries() -> void:
	var registry := load(REGISTRY_PATH) as FeatureRegistry
	var game_content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(game_content.feature_flags.get_enabled_features().size(), 12)
	assert_eq(
		registry.get_enabled_entries(game_content.feature_flags).size(),
		9,
		"Schmelze, Schmiede und Juwelier ersetzen die Stationen im Lager"
	)


func test_with_the_stations_in_the_inventory_the_navigation_has_no_smelting_entry() -> void:
	var registry := _complete_registry()
	var flags := FeatureFlags.new()
	flags.stations_in_inventory = true

	var labels: Array[String] = []
	for entry in registry.get_enabled_entries(flags):
		labels.append(entry.label)

	assert_false(labels.has("SMELTING"))
	assert_false(labels.has("SMITHING"))
	assert_false(labels.has("JEWELCRAFTING"))
	assert_true(flags.is_replaced_by_station(FeatureFlags.Feature.SMELTING))
	assert_true(flags.is_replaced_by_station(FeatureFlags.Feature.SMITHING))
	assert_true(flags.is_replaced_by_station(FeatureFlags.Feature.JEWELCRAFTING))


func test_without_the_flag_the_navigation_keeps_the_smelting_entry() -> void:
	var registry := _complete_registry()
	var flags := FeatureFlags.new()
	flags.stations_in_inventory = false

	var labels: Array[String] = []
	for entry in registry.get_enabled_entries(flags):
		labels.append(entry.label)

	assert_true(labels.has("SMELTING"))


func test_an_entry_without_a_panel_is_not_built() -> void:
	assert_false(_entry(FeatureFlags.Feature.BOSS, "Boss").is_built())
	assert_true(_entry(FeatureFlags.Feature.BOSS, "Boss", PackedScene.new()).is_built())


func test_get_entry_of_a_missing_feature_is_null() -> void:
	var registry := FeatureRegistry.new()

	assert_null(registry.get_entry(FeatureFlags.Feature.BOSS))


func test_a_complete_registry_is_valid() -> void:
	assert_eq(_complete_registry().validate(), [] as Array[String])


func test_a_missing_feature_is_rejected() -> void:
	var registry := _complete_registry()
	registry.entries.remove_at(3)

	assert_string_contains(" ".join(registry.validate()), "BOSS")


func test_a_duplicate_feature_is_rejected() -> void:
	var registry := _complete_registry()
	registry.entries.append(_entry(FeatureFlags.Feature.SMELTING, "Nochmal"))

	assert_string_contains(" ".join(registry.validate()), "SMELTING")


func test_an_empty_label_is_rejected() -> void:
	var registry := _complete_registry()
	registry.entries[0].label = ""

	assert_string_contains(" ".join(registry.validate()), "label fehlt")


func test_a_missing_entry_is_rejected() -> void:
	var registry := _complete_registry()
	registry.entries[1] = null

	assert_string_contains(" ".join(registry.validate()), "entries[1] fehlt")
