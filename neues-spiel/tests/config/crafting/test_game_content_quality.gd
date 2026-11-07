extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität, Etappe 2): `GameContent` kennt die Qualitäts-Config
# und den Effekt-Pool, damit der Ladecheck des Spielstands Effekt-IDs prüfen kann.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_the_real_content_has_the_quality_config_and_the_pool() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_not_null(content.quality_config)
	assert_not_null(content.artwork_effect_pool)
	assert_eq(content.validate(), [] as Array[String])


func test_a_missing_quality_config_and_pool_are_reported() -> void:
	var content := ContentFixture.build_content()
	content.quality_config = null
	content.artwork_effect_pool = null

	var problems := " ".join(content.validate())

	assert_string_contains(problems, "quality_config fehlt")
	assert_string_contains(problems, "artwork_effect_pool fehlt")


func test_problems_of_the_quality_config_are_prefixed() -> void:
	var content := ContentFixture.build_content()
	content.quality_config = QualityConfig.new()

	var problems := " ".join(content.validate())

	assert_string_contains(problems, "quality_config: Stufe NORMAL fehlt")


func test_problems_of_the_pool_are_prefixed() -> void:
	var content := ContentFixture.build_content()
	content.artwork_effect_pool = ArtworkEffectPool.new()

	assert_string_contains(" ".join(content.validate()), "artwork_effect_pool: entries")


func test_the_fixture_content_is_still_valid() -> void:
	assert_eq(ContentFixture.build_content().validate(), [] as Array[String])
