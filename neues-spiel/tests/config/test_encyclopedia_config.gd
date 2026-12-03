extends GutTest

# Neu (Enzyklopädie, Etappe 1): Kapitel und Texte prüfen sich selbst (Regel 8).

const CONFIG_DIR: String = "res://src/config/encyclopedia"


func test_every_config_file_is_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIR, EncyclopediaConfig)

	assert_gt(configs.size(), 0)
	for config in configs:
		assert_eq((config as EncyclopediaConfig).validate(), [] as Array[String])


func test_a_page_in_two_chapters_is_rejected() -> void:
	var chapter := EncyclopediaChapterDef.new()
	chapter.title = "A"
	chapter.categories = [InfoSection.Category.SHOP] as Array[InfoSection.Category]
	var config := EncyclopediaConfig.new()
	config.info = EncyclopediaInfoConfig.new()
	config.search_icon = PlaceholderTexture2D.new()
	config.chapters = [chapter, chapter] as Array[EncyclopediaChapterDef]

	assert_eq(
		config.validate(), ["chapters[1]: Seite SHOP steht in mehreren Kapiteln."] as Array[String]
	)


func test_a_chapter_needs_a_title_and_pages() -> void:
	assert_eq(EncyclopediaChapterDef.new().validate().size(), 2)


func test_the_button_config_is_valid() -> void:
	var config := load(CONFIG_DIR + "/encyclopedia_button_config.tres") as EncyclopediaButtonConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(EncyclopediaButtonConfig.new().validate().size(), 1)


func test_the_search_needs_its_magnifier() -> void:
	var config := load(CONFIG_DIR + "/encyclopedia_config.tres").duplicate() as EncyclopediaConfig
	config.search_icon = null

	assert_has(config.validate(), "search_icon fehlt.")
