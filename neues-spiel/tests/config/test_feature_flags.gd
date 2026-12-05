extends GutTest

# Portiert aus features.config.ts (TheIdle), ohne TS-Vorlage für Tests (die Referenz hat keinen Test
# dafür). `FEATURE_FLAGS` ist dort ein `Record<FeatureKey, boolean>`, "central on/off switch for
# every feature module": Ein Flag auf false nimmt das Modul aus der Navigation. Hier sind die
# Features ein Enum (Regel 4) mit den neun Modulen des Spiels (seit 15.11.2026 mit dem Passivbaum;
# Holzfäller, Bergbau und Sägewerk entfallen, Beschluss 19); jedes hat ein bool-Feld in der
# Resource.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config"
const FEATURE_FLAGS_PATH: String = "res://src/config/feature_flags.tres"


func _all_off() -> FeatureFlags:
	var flags := FeatureFlags.new()
	flags.smelting = false
	flags.smithing = false
	flags.jewelcrafting = false
	flags.boss = false
	flags.dungeon = false
	flags.character = false
	flags.profile = false
	flags.talents = false
	flags.passive_tree = false
	flags.shop = false
	flags.encyclopedia = false
	flags.vocations = false
	return flags


func test_all_feature_flag_files_are_valid() -> void:
	var all_flags := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, FeatureFlags)

	assert_gt(all_flags.size(), 0, "Keine FeatureFlags-.tres unter %s" % CONFIG_DIRECTORY)
	for flags in all_flags:
		assert_eq((flags as FeatureFlags).validate(), [] as Array[String], flags.resource_path)


func test_the_real_flags_enable_every_feature_like_the_reference_project() -> void:
	# FEATURE_FLAGS in features.config.ts: jedes Modul steht auf true.
	var flags := load(FEATURE_FLAGS_PATH) as FeatureFlags
	assert_not_null(flags, "%s lässt sich nicht als FeatureFlags laden" % FEATURE_FLAGS_PATH)
	if flags == null:
		return

	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		assert_true(flags.is_enabled(feature), FeatureFlags.Feature.keys()[feature])


func test_the_features_are_the_twelve_modules_of_the_game() -> void:
	assert_eq(
		FeatureFlags.Feature.keys(),
		[
			"SMELTING",
			"SMITHING",
			"JEWELCRAFTING",
			"BOSS",
			"DUNGEON",
			"CHARACTER",
			"PROFILE",
			"TALENTS",
			"PASSIVE_TREE",
			"SHOP",
			"ENCYCLOPEDIA",
			"VOCATIONS",
		]
	)


func test_each_flag_switches_exactly_its_own_feature() -> void:
	for feature: FeatureFlags.Feature in FeatureFlags.Feature.values():
		var flags := _all_off()
		match feature:
			FeatureFlags.Feature.SMELTING:
				flags.smelting = true
			FeatureFlags.Feature.SMITHING:
				flags.smithing = true
			FeatureFlags.Feature.JEWELCRAFTING:
				flags.jewelcrafting = true
			FeatureFlags.Feature.BOSS:
				flags.boss = true
			FeatureFlags.Feature.DUNGEON:
				flags.dungeon = true
			FeatureFlags.Feature.CHARACTER:
				flags.character = true
			FeatureFlags.Feature.PROFILE:
				flags.profile = true
			FeatureFlags.Feature.TALENTS:
				flags.talents = true
			FeatureFlags.Feature.PASSIVE_TREE:
				flags.passive_tree = true
			FeatureFlags.Feature.SHOP:
				flags.shop = true
			FeatureFlags.Feature.ENCYCLOPEDIA:
				flags.encyclopedia = true
			FeatureFlags.Feature.VOCATIONS:
				flags.vocations = true

		var enabled_features := flags.get_enabled_features()

		assert_eq(enabled_features, [feature] as Array[FeatureFlags.Feature])


func test_the_enabled_features_come_in_the_order_of_the_enum() -> void:
	var flags := FeatureFlags.new()
	flags.smithing = false
	flags.dungeon = false

	assert_eq(
		flags.get_enabled_features(),
		(
			[
				FeatureFlags.Feature.SMELTING,
				FeatureFlags.Feature.JEWELCRAFTING,
				FeatureFlags.Feature.BOSS,
				FeatureFlags.Feature.CHARACTER,
				FeatureFlags.Feature.PROFILE,
				FeatureFlags.Feature.TALENTS,
				FeatureFlags.Feature.PASSIVE_TREE,
				FeatureFlags.Feature.SHOP,
				FeatureFlags.Feature.ENCYCLOPEDIA,
				FeatureFlags.Feature.VOCATIONS,
			]
			as Array[FeatureFlags.Feature]
		)
	)


func test_a_disabled_feature_is_not_enabled() -> void:
	var flags := FeatureFlags.new()
	flags.boss = false

	assert_false(flags.is_enabled(FeatureFlags.Feature.BOSS))
	assert_true(flags.is_enabled(FeatureFlags.Feature.DUNGEON))


func test_a_new_resource_enables_every_feature() -> void:
	var flags := FeatureFlags.new()

	assert_eq(flags.get_enabled_features().size(), 12)
	assert_eq(flags.validate(), [] as Array[String])


func test_flags_with_every_feature_off_are_rejected() -> void:
	# Ohne ein einziges Feature gäbe es nichts in der Navigation.
	var problems := _all_off().validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if not problems.is_empty():
		assert_string_contains(problems[0], "mindestens ein Feature")


func test_one_enabled_feature_is_enough() -> void:
	var flags := _all_off()
	flags.profile = true

	assert_eq(flags.validate(), [] as Array[String])


func test_the_inventory_labels_flag_is_on_in_the_real_config() -> void:
	var flags := load(FEATURE_FLAGS_PATH) as FeatureFlags

	assert_true(flags.inventory_labels)


func test_the_inventory_labels_flag_is_not_a_navigation_feature() -> void:
	var flags := FeatureFlags.new()
	flags.inventory_labels = false

	assert_eq(flags.get_enabled_features().size(), FeatureFlags.Feature.size())
