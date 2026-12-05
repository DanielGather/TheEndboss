extends GutTest

# Neu (PRD Berufungen und Passivbaum 5.4/5.5, Etappe 7): Themen, Meisterschaften und
# Sektor-Schwellen in passive_tree.tres. Acht Themen mit je drei Meisterschaften (Regel 14: jedes
# Thema mit eigener Akzentfarbe), jeder der 32 Cluster mit einem bekannten Thema (Zuordnung aus
# Etappe 0; Gefolge aus PRD Zauber, Auslöser, Runenwörter 4.9 gehört zu Angriff), je Hauptsektor
# drei Schwellen. Die Prüfungen der Config lehnen Fehler ab.

const THEME_CLUSTER_COUNTS: Dictionary[StringName, int] = {
	&"angriff": 7,
	&"krit": 2,
	&"leben": 4,
	&"erneuerung": 6,
	&"tempo": 5,
	&"geschosse": 2,
	&"flaechen": 3,
	&"elemente": 3,
}
const DUNGEON_ONLY: Array[StringName] = [&"zweiter_atem", &"erfahrungsfluss", &"taktgeber"]

var _config: PassiveTreeConfig


func before_each() -> void:
	_config = SpecializationFixture.load_config().duplicate_deep(Resource.DEEP_DUPLICATE_ALL)


func test_the_real_tree_is_valid() -> void:
	assert_eq(_config.validate(), [] as Array[String])


func test_eight_themes_with_three_options_each() -> void:
	var colors: Array[Color] = []
	assert_eq(_config.specialization_themes.size(), 8)
	for theme in _config.specialization_themes:
		assert_eq(theme.options.size(), 3, String(theme.id))
		assert_false(colors.has(theme.accent_color), "eigene Akzentfarbe: %s" % theme.id)
		colors.append(theme.accent_color)


func test_every_cluster_belongs_to_its_theme_from_stage_0() -> void:
	var counts: Dictionary[StringName, int] = {}
	for cluster in _config.clusters:
		counts[cluster.specialization_theme] = counts.get(cluster.specialization_theme, 0) + 1
	assert_eq(_config.clusters.size(), 32)
	assert_eq(counts, THEME_CLUSTER_COUNTS)


func test_only_the_three_dungeon_options_are_marked() -> void:
	var marked: Array[StringName] = []
	for theme in _config.specialization_themes:
		for option in theme.options:
			if option.dungeon_only:
				marked.append(option.id)
	assert_eq(marked, DUNGEON_ONLY)


func test_the_options_do_not_count_toward_the_power() -> void:
	for theme in _config.specialization_themes:
		for option in theme.options:
			assert_eq(option.bonus.power_dps_factor, 1.0, String(option.id))
			assert_eq(option.bonus.power_ehp_factor, 1.0, String(option.id))


func test_a_cluster_with_an_unknown_theme_is_rejected() -> void:
	_config.clusters[0].specialization_theme = &"gibt_es_nicht"

	assert_false(_config.validate().is_empty())


func test_a_theme_without_three_options_is_rejected() -> void:
	_config.specialization_themes[0].options.pop_back()

	assert_false(_config.validate().is_empty())


func test_a_threshold_in_a_mixed_zone_is_rejected() -> void:
	_config.zone_thresholds[0].zone = PassiveZone.Zone.DESTRUCTION_AGILITY

	assert_false(_config.validate().is_empty())


func test_an_option_without_text_is_rejected() -> void:
	_config.specialization_themes[0].options[0].bonus.description = ""

	assert_false(_config.validate().is_empty())
